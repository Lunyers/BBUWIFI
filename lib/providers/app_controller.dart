import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../core/platform/wallpaper.dart' as wallpaper;
import '../core/settings_repository.dart';
import 'auth_controller.dart';
import 'log_controller.dart';
import 'settings_controller.dart';

/// 应用根状态：配置、认证、记录三个子控制器。
///
/// 子控制器各自 `notifyListeners`，这里统一转发给 [AppScope]，让视图只订阅
/// 一个入口；将来换状态管理只改本类与 `AppScope`。
class AppController extends ChangeNotifier {
  AppController({
    required this.settings,
    required this.auth,
    required this.logs,
  }) {
    settings.addListener(notifyListeners);
    auth.addListener(notifyListeners);
    logs.addListener(notifyListeners);
  }

  /// 生产环境的默认装配；[configDirOverride] 只用于测试与自检。
  factory AppController.production({String? configDirOverride}) {
    final repository = SettingsRepository(configDirOverride: configDirOverride);
    final logs = LogController(repository);
    return AppController(
      settings: SettingsController(repository),
      auth: AuthController(logs: logs),
      logs: logs,
    );
  }

  final SettingsController settings;
  final AuthController auth;
  final LogController logs;

  Future<void> load() async {
    await settings.load();
    await logs.load();
  }

  int? _wallpaperSeed;
  Uint8List? _wallpaperBytes;

  /// 桌面壁纸取出的主题色；尚未取到或系统不支持时为 null。
  int? get wallpaperSeed => _wallpaperSeed;

  /// 当前平台是否支持壁纸取色；设置页据此隐藏开关。
  bool get wallpaperSupported => wallpaper.wallpaperSupported;

  /// 桌面壁纸原图：给玻璃当背景层，等于把窗口后面的东西搬进画面再虚化。
  Uint8List? get wallpaperBytes => _wallpaperBytes;

  /// 读一次壁纸（原图 + 取色）。启动时调用；测试不调用，golden 才稳定。
  Future<void> loadWallpaperColor() async {
    final bytes = await wallpaper.wallpaperBytes();
    final seed = bytes == null ? null : await wallpaper.wallpaperSeedColor();
    if (bytes != null) _wallpaperBytes = bytes;
    if (seed != null) _wallpaperSeed = seed;
    if (bytes != null || seed != null) notifyListeners();
  }

  @override
  void dispose() {
    settings.removeListener(notifyListeners);
    auth.removeListener(notifyListeners);
    logs.removeListener(notifyListeners);
    settings.dispose();
    auth.dispose();
    logs.dispose();
    super.dispose();
  }
}
