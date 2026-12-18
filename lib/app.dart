import 'package:flutter/material.dart';

import 'common/app_info.dart';
import 'providers/app_controller.dart';
import 'providers/app_scope.dart';
import 'ui/theme/theme.dart';
import 'ui/theme/theme_mode.dart';
import 'views/shell/app_shell.dart';

class GiWiFiApp extends StatelessWidget {
  const GiWiFiApp({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: controller,
      child: ListenableBuilder(
        listenable: controller.settings,
        builder: (context, _) {
          final settings = controller.settings.settings;
          // 壁纸取色优先；取不到（测试环境、非 Windows、纯色壁纸）回落预设主色。
          final extracted = controller.wallpaperSeed;
          final seed = Color(
            settings.wallpaperColor && extracted != null
                ? extracted
                : settings.seedColor,
          );
          return MaterialApp(
            title: kAppName,
            debugShowCheckedModeBanner: false,
            theme: buildTheme(
              brightness: Brightness.light,
              seed: seed,
              colorStyle: settings.colorStyle,
              pureBlack: settings.pureBlack,
            ),
            darkTheme: buildTheme(
              brightness: Brightness.dark,
              seed: seed,
              colorStyle: settings.colorStyle,
              pureBlack: settings.pureBlack,
            ),
            themeMode: themeModeOf(settings.themeMode),
            home: const AppShell(),
          );
        },
      ),
    );
  }
}
