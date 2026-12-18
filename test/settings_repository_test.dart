import 'dart:convert';
import 'dart:io';

import 'package:bbuwifi/core/settings_repository.dart';
import 'package:bbuwifi/models/account_entry.dart';
import 'package:bbuwifi/models/log_entry.dart';
import 'package:bbuwifi/models/settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('giwifi_settings_test');
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  File settingsFile() =>
      File('${dir.path}${Platform.pathSeparator}settings.json');

  test('Settings.fromJson 缺字段回落默认值', () {
    final settings = Settings.fromJson(const <String, Object?>{});
    expect(settings.username, isEmpty);
    expect(settings.serverUrl, 'http://100.100.9.2');
    expect(settings.wlanAcName, 'GiWiFi_lnsfHG');
    expect(settings.profileId, 'pc');
    expect(settings.remember, isTrue);
  });

  test('Settings.fromJson 忽略类型不符的脏数据', () {
    final settings = Settings.fromJson(const <String, Object?>{
      'username': 42,
      'remember': 'yes',
      'server_url': null,
    });
    expect(settings.username, isEmpty);
    expect(settings.remember, isTrue);
    expect(settings.serverUrl, 'http://100.100.9.2');
  });

  test('保存后读取，且不留下临时文件', () async {
    final repo = SettingsRepository(configDirOverride: dir.path);
    await repo.save(
      const Settings(
        username: 'u1',
        password: 'p1',
        serverUrl: 'http://10.0.0.1',
        wlanAcName: 'AC',
        profileId: 'ipad',
        customUa: 'UA',
        remember: true,
      ),
    );

    final loaded = await repo.load();
    expect(loaded.username, 'u1');
    expect(loaded.profileId, 'ipad');
    expect(loaded.serverUrl, 'http://10.0.0.1');

    final names = await dir
        .list()
        .map((e) => e.path.split(Platform.pathSeparator).last)
        .toList();
    expect(names, contains('settings.json'));
    expect(names.where((name) => name.endsWith('.tmp')), isEmpty);
  });

  test('取消记住账号后清除凭据', () async {
    final repo = SettingsRepository(configDirOverride: dir.path);
    await repo.save(const Settings(username: 'u1', password: 'p1'));
    await repo.save(
      const Settings(username: 'u1', password: 'p1', remember: false),
    );

    final raw =
        jsonDecode(await settingsFile().readAsString()) as Map<String, dynamic>;
    expect(raw.containsKey(Settings.keyUsername), isFalse);
    expect(raw.containsKey(Settings.keyPassword), isFalse);

    final loaded = await repo.load();
    expect(loaded.username, isEmpty);
    expect(loaded.remember, isFalse);
  });

  test('损坏的 JSON 回落默认值，并可被下一次保存覆盖', () async {
    await settingsFile().writeAsString('{not json');

    final repo = SettingsRepository(configDirOverride: dir.path);
    final loaded = await repo.load();
    expect(loaded.serverUrl, 'http://100.100.9.2');

    await repo.save(const Settings(username: 'u2'));
    final reloaded =
        await SettingsRepository(configDirOverride: dir.path).load();
    expect(reloaded.username, 'u2');
  });

  test('并发追加日志不会互相覆盖', () async {
    final repo = SettingsRepository(configDirOverride: dir.path);
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    await Future.wait(<Future<void>>[
      repo.appendLog(
        LogEntry(time: now, device: 'pc', success: true, message: 'a'),
      ),
      repo.appendLog(
        LogEntry(
          time: now.add(const Duration(seconds: 1)),
          device: 'ipad',
          success: false,
          message: 'b',
        ),
      ),
    ]);

    final log = await repo.loadLog();
    expect(log.length, 2);
    expect(log.map((e) => e.message), containsAll(<String>['a', 'b']));
  });

  test('日志按时间倒序保留上限', () async {
    final repo =
        SettingsRepository(configDirOverride: dir.path, maxLogEntries: 3);
    final now = DateTime.fromMillisecondsSinceEpoch(1700000000000);
    for (var i = 0; i < 5; i++) {
      await repo.appendLog(
        LogEntry(
          time: now.add(Duration(seconds: i)),
          device: 'pc',
          success: true,
          message: 'm$i',
        ),
      );
    }

    final log = await repo.loadLog();
    expect(log.length, 3);
    expect(log.map((e) => e.message).toList(), <String>['m4', 'm3', 'm2']);
  });

  test('日志损坏时按空列表处理', () async {
    await settingsFile().writeAsString(
      jsonEncode(<String, Object?>{'log': 'oops'}),
    );
    final repo = SettingsRepository(configDirOverride: dir.path);
    expect(await repo.loadLog(), isEmpty);
  });

  test('账号列表：密码逐条加密落盘，读取还原；不记住时整表清除', () async {
    final repo = SettingsRepository(configDirOverride: dir.path);
    await repo.save(
      const Settings(
        username: 'u1',
        password: 'p1',
        accounts: <AccountEntry>[
          AccountEntry(username: 'u1', password: 'p1'),
          AccountEntry(username: 'u2', password: 'p2'),
        ],
      ),
    );

    final raw =
        jsonDecode(await settingsFile().readAsString()) as Map<String, dynamic>;
    final stored = (raw[Settings.keyAccounts] as List).cast<Map>();
    if (Platform.isWindows) {
      expect('${stored.first['password']}', startsWith('dpapi:'));
    }

    final loaded = await repo.load();
    expect(loaded.accounts.map((a) => a.username), <String>['u1', 'u2']);
    expect(loaded.accounts.last.password, 'p2');

    await repo
        .save(const Settings(username: 'u1', password: 'p1', remember: false));
    final cleared =
        jsonDecode(await settingsFile().readAsString()) as Map<String, dynamic>;
    expect(cleared.containsKey(Settings.keyAccounts), isFalse);
  });

  test('记住密码时落盘的不是明文，读取仍能还原', () async {
    final repo = SettingsRepository(configDirOverride: dir.path);
    await repo.save(
      const Settings(username: 'u1', password: 'secret-pw', remember: true),
    );

    final raw =
        jsonDecode(await settingsFile().readAsString()) as Map<String, dynamic>;
    if (Platform.isWindows) {
      expect('${raw[Settings.keyPassword]}', startsWith('dpapi:'));
      expect(raw[Settings.keyPassword], isNot('secret-pw'));
    }
    final loaded = await repo.load();
    expect(loaded.password, 'secret-pw');
  });
}
