import 'dart:async';
import 'dart:io';

import 'package:bbuwifi/common/errors.dart';
import 'package:bbuwifi/core/auth_service.dart';
import 'package:bbuwifi/core/settings_repository.dart';
import 'package:bbuwifi/models/log_entry.dart';
import 'package:bbuwifi/models/settings.dart';
import 'package:bbuwifi/providers/auth_controller.dart';
import 'package:bbuwifi/providers/log_controller.dart';
import 'package:bbuwifi/providers/settings_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthService extends AuthService {
  _FakeAuthService({
    this.outcome = const LoginSuccess(),
    this.error,
    this.status = OnlineStatus.online,
  });

  final LoginOutcome outcome;
  final Object? error;
  final OnlineStatus status;

  @override
  Future<LoginOutcome> login({
    required String username,
    required String password,
    required String userAgent,
    String accountType = '2',
    Future<bool> Function(String rebindInfo)? onRebindConfirm,
    Future<bool> Function()? onSwitchConfirm,
    void Function(LoginStage stage)? onStage,
  }) async {
    onStage?.call(LoginStage.submitting);
    if (error != null) throw error!;
    return outcome;
  }

  @override
  Future<OnlineStatus> checkOnline(String userAgent) async => status;
}

/// 卡在认证中，用于观察 busy 期间的阶段与文案。
class _SlowAuthService extends AuthService {
  _SlowAuthService(this.gate);

  final Completer<void> gate;

  @override
  Future<LoginOutcome> login({
    required String username,
    required String password,
    required String userAgent,
    String accountType = '2',
    Future<bool> Function(String rebindInfo)? onRebindConfirm,
    Future<bool> Function()? onSwitchConfirm,
    void Function(LoginStage stage)? onStage,
  }) async {
    onStage?.call(LoginStage.submitting);
    await gate.future;
    return const LoginSuccess();
  }
}

void main() {
  late Directory dir;
  late SettingsRepository repository;
  late LogController logs;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('giwifi_controller_test');
    repository = SettingsRepository(configDirOverride: dir.path);
    logs = LogController(repository);
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('SettingsController 读取默认值并写回仓储', () async {
    final controller = SettingsController(repository);
    await controller.load();
    expect(controller.settings.serverUrl, 'http://100.100.9.2');

    await controller.save(
      const Settings(username: 'u1', password: 'p1', profileId: 'ipad'),
    );
    expect(controller.settings.username, 'u1');

    final reloaded =
        await SettingsRepository(configDirOverride: dir.path).load();
    expect(reloaded.username, 'u1');
    expect(reloaded.profileId, 'ipad');
  });

  test('LogController 先更新内存再落盘，清空同步', () async {
    await logs.load();
    final entry = LogEntry(
      time: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      device: '电脑',
      success: true,
      message: '认证成功',
    );
    await logs.append(entry);

    expect(logs.entries, hasLength(1));
    expect(logs.entries.single.message, '认证成功');
    expect((await repository.loadLog()).single.message, '认证成功');

    await logs.clear();
    expect(logs.entries, isEmpty);
    expect(await repository.loadLog(), isEmpty);
  });

  test('认证成功：busy 复位、状态在线、写入记录', () async {
    final auth = AuthController(
      logs: logs,
      createService: (_, __) => _FakeAuthService(
        outcome: const LoginSuccess(onlineDuration: '00:01:00'),
      ),
    );

    await auth.login(
      settings: const Settings(username: 'u', password: 'p'),
      userAgent: 'UA',
      deviceLabel: '电脑',
    );

    expect(auth.busy, isFalse);
    expect(auth.success, isTrue);
    expect(auth.onlineStatus, OnlineStatus.online);
    expect(auth.message, contains('认证成功'));
    expect(auth.outcome, isA<LoginSuccess>());
    expect(logs.entries.single.success, isTrue);
    expect(logs.entries.single.device, '电脑');
  });

  test('认证失败：友好文案、未知状态、记录失败', () async {
    final auth = AuthController(
      logs: logs,
      createService: (_, __) => _FakeAuthService(error: const PortalTimeout()),
    );

    await auth.login(
      settings: const Settings(username: 'u', password: 'p'),
      userAgent: 'UA',
      deviceLabel: '手机',
    );

    expect(auth.busy, isFalse);
    expect(auth.success, isFalse);
    expect(auth.onlineStatus, OnlineStatus.unknown);
    expect(auth.message, '连接认证服务器超时，请稍后重试');
    expect(logs.entries.single.success, isFalse);
  });

  test('取消认证显示已停止', () async {
    final auth = AuthController(
      logs: logs,
      createService: (_, __) =>
          _FakeAuthService(error: const AuthCancelledException()),
    );

    await auth.login(
      settings: const Settings(username: 'u', password: 'p'),
      userAgent: 'UA',
      deviceLabel: '电脑',
    );

    expect(auth.message, '认证已停止');
    expect(auth.success, isFalse);
  });

  test('检查状态：离线文案与状态一致', () async {
    final auth = AuthController(
      logs: logs,
      createService: (_, __) => _FakeAuthService(status: OnlineStatus.offline),
    );

    await auth.checkOnline(
      settings: const Settings(),
      userAgent: 'UA',
    );

    expect(auth.checking, isFalse);
    expect(auth.onlineStatus, OnlineStatus.offline);
    expect(auth.success, isFalse);
    expect(auth.message, '当前设备未认证（离线）');
  });

  test('进度与结局分离：进行中只有阶段，结束后才有结果文案', () async {
    final gate = Completer<void>();
    final auth = AuthController(
      logs: logs,
      createService: (_, __) => _SlowAuthService(gate),
    );

    final running = auth.login(
      settings: const Settings(username: 'u', password: 'p'),
      userAgent: 'UA',
      deviceLabel: '电脑',
    );
    await Future<void>.delayed(Duration.zero);

    expect(auth.busy, isTrue);
    expect(auth.stage, LoginStage.submitting);
    expect(auth.progressMessage, '正在提交认证…');
    expect(auth.message, isNull);

    gate.complete();
    await running;

    expect(auth.busy, isFalse);
    expect(auth.stage, LoginStage.done);
    expect(auth.message, contains('认证成功'));
  });
}
