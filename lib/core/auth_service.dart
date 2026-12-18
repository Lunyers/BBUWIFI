import 'dart:async';

import '../common/cancel_token.dart';
import 'portal/login_outcome.dart';
import 'portal/login_stage.dart';
import 'portal/online_status.dart';
import 'portal/portal_client.dart';

export '../common/errors.dart' show AuthCancelledException;
export 'portal/login_outcome.dart';
export 'portal/login_stage.dart';
export 'portal/online_status.dart';

/// GiWiFi gportal 认证流程（零第三方依赖）。
///
/// 完整流程（与门户页 JS 一致）：
/// 1. 以指定 UA 请求登录页，服务器据此渲染 device_type 等隐藏字段
/// 2. 组装表单 -> AES-128-CBC + ZeroPadding 加密
/// 3. POST /gportal/Web/loginAction
///    - status=1：认证成功，进一步查询在线时长
///    - resultCode=124：服务器要求确认“更换绑定设备”，
///      POST resultData 提交换绑 -> 等待 6 秒冷却 -> 自动再次认证
///    - resultCode=40：跟随服务器要求跳转后重试
///    - 其余错误码直接返回服务器提示
///
/// HTTP 细节由 [PortalClient] 负责，本类只保留重试与换绑等流程编排。
class AuthService {
  AuthService({
    this.baseUrl = 'http://100.100.9.2',
    this.wlanAcName = 'GiWiFi_lnsfHG',
    this.timeout = const Duration(seconds: 10),
    this.rebindCooldown = const Duration(seconds: 6),
    this.portalCooldown = const Duration(seconds: 6),
    this.verifyInterval = const Duration(seconds: 2),
  });

  final String baseUrl;
  final String wlanAcName;
  final Duration timeout;

  /// 提交换绑后、再次认证前的冷却时间（门户页大约 6 秒后允许再次点击）。
  final Duration rebindCooldown;

  /// 门户登录接口自身的频率限制冷却（提示“请5秒后再试”，含注销后立即登录）。
  final Duration portalCooldown;

  /// status=1 后轮询 logout 页确认上线的时间间隔。
  final Duration verifyInterval;

  CancelToken _cancelToken = CancelToken();
  PortalClient? _portal;

  bool get isCancelled => _cancelToken.isCancelled;

  /// 中断当前认证流程。关闭 socket 后 Android 上也能立即返回。
  void cancel() {
    _cancelToken.cancel();
    _portal?.close();
    _portal = null;
  }

  PortalClient _session() {
    return _portal ??= PortalClient(
      baseUrl: baseUrl,
      wlanAcName: wlanAcName,
      timeout: timeout,
      verifyInterval: verifyInterval,
      cancelToken: _cancelToken,
    );
  }

  /// 每次认证都开新会话（清空旧 Cookie）；已取消的实例可再次认证。
  void _resetSession() {
    if (_cancelToken.isCancelled) _cancelToken = CancelToken();
    _portal?.close();
    _portal = PortalClient(
      baseUrl: baseUrl,
      wlanAcName: wlanAcName,
      timeout: timeout,
      verifyInterval: verifyInterval,
      cancelToken: _cancelToken,
    );
  }

  // ================= 一键认证（含换绑 + 冷却 + 二次认证） =================

  /// [onRebindConfirm]：需要换绑时回调，返回 true 表示用户确认；
  /// [onStage]：流程进度回调，只报告阶段，结局仍由返回值表达。
  Future<LoginOutcome> login({
    required String username,
    required String password,
    required String userAgent,
    String accountType = '2',
    Future<bool> Function(String rebindInfo)? onRebindConfirm,
    Future<bool> Function()? onSwitchConfirm,
    void Function(LoginStage stage)? onStage,
  }) async {
    _resetSession();
    final portal = _session();

    void report(LoginStage stage) {
      try {
        onStage?.call(stage);
      } catch (_) {
        // 界面回调异常不影响认证主流程
      }
    }

    var rebindDone = false;
    for (var round = 1; round <= 6; round++) {
      _cancelToken.throwIfCancelled();
      report(LoginStage.submitting);

      final result = await portal.submitCredentials(
        username: username,
        password: password,
        userAgent: userAgent,
        accountType: accountType,
      );

      if (result is AlreadyOnline) {
        // 已在线并不能证明账号密码正确。询问用户是否下线切换；
        // 取消或注销失败时都按“未完成认证”返回，绝不显示认证成功。
        final confirmed =
            await (onSwitchConfirm?.call() ?? Future<bool>.value(false));
        if (!confirmed) {
          return const LoginFailed(
            message: '当前设备已在线，已取消切换（未验证账号密码）',
            deviceOnline: true,
          );
        }
        report(LoginStage.preparing);
        if (!await portal.logout(userAgent)) {
          return const LoginFailed(
            message: '注销失败，无法切换设备；请先在网页端手动下线后重试',
          );
        }
        report(LoginStage.coolingDown);
        await _sleep(portalCooldown);
        continue;
      }

      if (result is LoginSuccess) {
        // 只有 loginAction 返回 status=1 才算成功，且成功后还要复核
        // 设备是否真实上线，避免“密码错误也显示成功”的假成功。
        // 门户在 status=1 后是异步放行，需轮询 logout 页直到 si 出现。
        report(LoginStage.verifying);
        if (await portal.verifyOnline(userAgent) != OnlineStatus.online) {
          return LoginFailed(
            message: '服务器提示成功，但设备未检测到在线，请核对账号密码后重试',
            raw: result.raw,
          );
        }
        final duration = await portal.fetchOnlineDuration(userAgent);
        return LoginSuccess(onlineDuration: duration, raw: result.raw);
      }

      if (result is RebindRequired) {
        if (rebindDone) {
          // 已换绑一次但服务器仍要求确认，可能是绑定尚未生效，
          // 不再重复消耗“更换设备次数”，等待后直接重试登录。
          report(LoginStage.coolingDown);
          await _sleep(const Duration(seconds: 8));
          continue;
        }
        final info = result.info;
        report(LoginStage.rebinding);
        final confirmed =
            await (onRebindConfirm?.call(info) ?? Future<bool>.value(false));
        if (!confirmed) {
          return const LoginFailed(message: '已取消换绑，认证未完成');
        }
        report(LoginStage.submitting);
        await portal.confirmRebind(result.url ?? '', userAgent);
        rebindDone = true;
        report(LoginStage.coolingDown);
        await _sleep(rebindCooldown);
        continue;
      }

      if (result is RedirectRequired && result.url.isNotEmpty) {
        report(LoginStage.preparing);
        try {
          await portal.getText(portal.abs(result.url), userAgent);
        } catch (_) {
          // 跳转失败不影响重试
        }
        continue;
      }

      // 门户限流既可能是固定文案，也可能只带数字错误码（102 = 操作过于频繁），
      // 按中文关键词猜会随校区改文案失效，所以优先看 resultCode。
      final throttled = result is LoginFailed &&
          (result.resultCode == '102' ||
              result.message.contains('频繁') ||
              result.message.contains('稍后'));
      if (throttled) {
        report(LoginStage.coolingDown);
        await _sleep(portalCooldown);
        continue;
      }

      return result;
    }

    return const LoginFailed(message: '多次尝试仍未成功，请稍后重试');
  }

  /// 当前设备在线状态。
  /// 登录页在 PC 端无论在线与否都渲染表单，不能作为依据；
  /// 以 logout 页是否下发 si 为准确信号。
  Future<OnlineStatus> checkOnline(String userAgent) {
    return _session().checkOnline(userAgent);
  }

  /// 只下线当前设备，不重新认证。
  Future<bool> logout(String userAgent) {
    return _session().logout(userAgent);
  }

  /// 可被 cancel() 打断的等待。
  Future<void> _sleep(Duration duration) async {
    final end = DateTime.now().add(duration);
    while (DateTime.now().isBefore(end)) {
      _cancelToken.throwIfCancelled();
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }
}
