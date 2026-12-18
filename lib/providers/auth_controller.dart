import 'package:flutter/foundation.dart';

import '../common/app_log.dart';
import '../common/errors.dart';
import '../common/formatting.dart';
import '../core/auth_service.dart';
import '../models/log_entry.dart';
import '../models/settings.dart';
import 'log_controller.dart';

/// 认证动作与结果状态。
///
/// 进度（[stage]）与结局（[outcome]）分开保存：视图按 [stage] 画进度，
/// 按 [outcome] 画结果横幅，不再靠进度文案推断成败。
class AuthController extends ChangeNotifier {
  AuthController({
    required LogController logs,
    AuthService Function(String baseUrl, String wlanAcName)? createService,
  })  : _logs = logs,
        _createService = createService ?? _defaultService;

  static const Map<OnlineStatus, String> _statusMessages =
      <OnlineStatus, String>{
    OnlineStatus.online: '当前设备已在线',
    OnlineStatus.offline: '当前设备未认证（离线）',
    OnlineStatus.unknown: '状态未知（可能不在校园网）',
  };

  static AuthService _defaultService(String baseUrl, String wlanAcName) {
    return AuthService(
      baseUrl: normalizeBaseUrl(baseUrl),
      wlanAcName: wlanAcName.trim(),
    );
  }

  final LogController _logs;
  final AuthService Function(String baseUrl, String wlanAcName) _createService;

  AuthService? _active;
  LoginStage _stage = LoginStage.idle;
  LoginOutcome? _outcome;
  String? _message;
  bool _success = false;
  bool _busy = false;
  bool _checking = false;
  bool _cancelling = false;
  OnlineStatus? _onlineStatus;

  LoginStage get stage => _stage;
  LoginOutcome? get outcome => _outcome;
  String? get message => _message;
  bool get success => _success;
  bool get busy => _busy;
  bool get checking => _checking;
  OnlineStatus? get onlineStatus => _onlineStatus;

  /// 进行中的进度文案；没有进行中的认证时为 null。
  String? get progressMessage {
    if (_cancelling) return '正在停止认证…';
    return switch (_stage) {
      LoginStage.idle || LoginStage.done => null,
      LoginStage.preparing => '正在准备认证…',
      LoginStage.submitting => '正在提交认证…',
      LoginStage.rebinding => '正在处理换绑…',
      LoginStage.coolingDown => '门户冷却中，稍后自动重试…',
      LoginStage.verifying => '正在确认设备上线…',
    };
  }

  /// 执行一次完整认证；进度通过 [progressMessage] 实时更新。
  Future<void> login({
    required Settings settings,
    required String userAgent,
    required String deviceLabel,
    Future<bool> Function(String info)? onRebindConfirm,
    Future<bool> Function()? onSwitchConfirm,
  }) async {
    if (_busy) return;

    _busy = true;
    _cancelling = false;
    _stage = LoginStage.preparing;
    _outcome = null;
    _message = null;
    _success = false;
    notifyListeners();
    AppLog.info('auth', '开始认证：$deviceLabel');

    final auth = _createService(settings.serverUrl, settings.wlanAcName);
    _active = auth;
    try {
      final outcome = await auth.login(
        username: settings.username,
        password: settings.password,
        userAgent: userAgent,
        onRebindConfirm: onRebindConfirm,
        onSwitchConfirm: onSwitchConfirm,
        onStage: (stage) {
          _stage = stage;
          notifyListeners();
        },
      );
      _outcome = outcome;
      _message = outcome.message;
      _success = outcome.success;
      _stage = LoginStage.done;
      // 取消切换、注销失败等失败结局里设备其实还在线，不能一律标成离线。
      _onlineStatus = outcome.success
          ? OnlineStatus.online
          : (outcome is LoginFailed && outcome.deviceOnline
              ? OnlineStatus.online
              : OnlineStatus.offline);
      notifyListeners();
      AppLog.info('auth', '认证结果：${outcome.message}');
      await _logs.append(
        LogEntry(
          time: DateTime.now(),
          device: deviceLabel,
          success: outcome.success,
          message: outcome.message,
          detail: sanitizeDiagnostic(outcome.raw),
        ),
      );
    } catch (error) {
      final cancelled = error is AuthCancelledException || auth.isCancelled;
      final message = cancelled ? '认证已停止' : userFacingMessage(error);
      _stage = LoginStage.done;
      _success = false;
      _message = message;
      _onlineStatus = OnlineStatus.unknown;
      notifyListeners();
      AppLog.warn('auth', '认证中断：$message');
      await _logs.append(
        LogEntry(
          time: DateTime.now(),
          device: deviceLabel,
          success: false,
          message: message,
        ),
      );
    } finally {
      if (identical(_active, auth)) _active = null;
      _busy = false;
      _cancelling = false;
      notifyListeners();
    }
  }

  /// 查询当前设备在线状态；失败时显示友好文案并标记未知。
  Future<void> checkOnline({
    required Settings settings,
    required String userAgent,
  }) async {
    if (_checking) return;

    _checking = true;
    notifyListeners();
    try {
      final status = await _createService(
        settings.serverUrl,
        settings.wlanAcName,
      ).checkOnline(userAgent);
      _onlineStatus = status;
      _success = status == OnlineStatus.online;
      _message = _statusMessages[status];
      AppLog.info('auth', '在线状态：$message');
    } catch (error) {
      _onlineStatus = OnlineStatus.unknown;
      _success = false;
      _message = userFacingMessage(error);
      AppLog.warn('auth', '状态检测失败：$_message');
    } finally {
      _checking = false;
      notifyListeners();
    }
  }

  /// 中断正在进行的认证。
  void cancel() {
    if (!_busy) return;
    _active?.cancel();
    _cancelling = true;
    notifyListeners();
  }

  /// 只注销当前在线设备，不重新认证。
  ///
  /// 与「认证 → 已在线 → 下线并切换」区分开：这里不涉及账号密码，
  /// 门户没有在线会话时（例如网关隔离放行）也只能给出失败提示。
  Future<void> logout({
    required Settings settings,
    required String userAgent,
    required String deviceLabel,
  }) async {
    if (_busy) return;
    _busy = true;
    _cancelling = false;
    _stage = LoginStage.preparing;
    _message = '正在注销当前设备…';
    _success = false;
    notifyListeners();

    final auth = _createService(settings.serverUrl, settings.wlanAcName);
    _active = auth;
    try {
      final ok = await auth.logout(userAgent);
      _stage = LoginStage.done;
      final message = ok ? '已下线当前设备' : '下线失败：门户没有这台设备的在线会话';
      _message = message;
      if (ok) _onlineStatus = OnlineStatus.offline;
      notifyListeners();
      AppLog.info('auth', '注销结果：$message');
      await _logs.append(
        LogEntry(
          time: DateTime.now(),
          device: deviceLabel,
          success: ok,
          message: message,
        ),
      );
    } catch (error) {
      _stage = LoginStage.done;
      final message = userFacingMessage(error);
      _message = message;
      notifyListeners();
      AppLog.warn('auth', '注销中断：$message');
      await _logs.append(
        LogEntry(
          time: DateTime.now(),
          device: deviceLabel,
          success: false,
          message: message,
        ),
      );
    } finally {
      if (identical(_active, auth)) _active = null;
      _busy = false;
      _cancelling = false;
      notifyListeners();
    }
  }

  /// 页面销毁时终止在途请求，但不改变界面状态。
  void abort() {
    _active?.cancel();
  }
}
