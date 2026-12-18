import 'dart:io';

import 'package:bbuwifi/core/settings_repository.dart';
import 'package:bbuwifi/enum/app_color_style.dart';
import 'package:bbuwifi/enum/app_theme_mode.dart';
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

  test('自定义设备用填写的 UA，预设设备取内置 UA', () {
    const custom = Settings(profileId: 'custom', customUa: ' MyUA ');
    expect(custom.profile.id, 'custom');
    expect(custom.profile.userAgent, 'MyUA');

    const preset = Settings(profileId: 'ipad');
    expect(preset.profile.userAgent, contains('iPad'));
  });

  test('账号列表：跳过脏条目、按账号去重、并入当前账号', () {
    final parsed = Settings.fromJson(const <String, Object?>{
      'username': 'u2',
      'password': 'p2',
      'accounts': <Object?>[
        <String, Object?>{'username': 'u1', 'password': 'p1'},
        <String, Object?>{'username': 'u1', 'password': 'dup'},
        <String, Object?>{'username': ''},
        'oops',
        <String, Object?>{'username': 'u2', 'password': 'p2'},
      ],
    });
    expect(parsed.accounts.map((a) => a.username), <String>['u1', 'u2']);
    expect(parsed.accounts.first.password, 'p1');

    // 旧配置没有 accounts：把当前账号补进去，界面才有的可选。
    final legacy = Settings.fromJson(const <String, Object?>{
      'username': 'u9',
      'password': 'p9',
    });
    expect(legacy.accounts.single.username, 'u9');
    expect(legacy.accounts.single.password, 'p9');
  });

  test('账号列表超过上限时截断', () {
    final raw = <Object?>[
      for (var i = 0; i < Settings.maxAccounts + 5; i++)
        <String, Object?>{'username': 'u$i', 'password': 'p'},
    ];
    final parsed = Settings.fromJson(<String, Object?>{'accounts': raw});
    expect(parsed.accounts, hasLength(Settings.maxAccounts));
  });

  test('外观字段缺省与脏值回落默认', () {
    final fallback = Settings.fromJson(const <String, Object?>{});
    expect(fallback.themeMode, AppThemeMode.system);
    expect(fallback.colorStyle, AppColorStyle.vivid);
    expect(fallback.seedColor, Settings.defaultSeedColor);
    expect(fallback.pureBlack, isFalse);

    final dirty = Settings.fromJson(const <String, Object?>{
      'theme_mode': 'neon',
      'color_style': 7,
      'seed_color': -1,
      'pure_black': 'yes',
    });
    expect(dirty.themeMode, AppThemeMode.system);
    expect(dirty.colorStyle, AppColorStyle.vivid);
    expect(dirty.seedColor, Settings.defaultSeedColor);
    expect(dirty.pureBlack, isFalse);
  });

  test('外观字段可往返存储', () async {
    final repository = SettingsRepository(configDirOverride: dir.path);
    await repository.save(
      const Settings(
        themeMode: AppThemeMode.dark,
        seedColor: 0xFFF3D223,
        colorStyle: AppColorStyle.tinted,
        pureBlack: true,
      ),
    );

    final loaded = await repository.load();
    expect(loaded.themeMode, AppThemeMode.dark);
    expect(loaded.seedColor, 0xFFF3D223);
    expect(loaded.colorStyle, AppColorStyle.tinted);
    expect(loaded.pureBlack, isTrue);
  });
}
