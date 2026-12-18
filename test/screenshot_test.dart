import 'dart:io';

import 'package:bbuwifi/providers/app_controller.dart';
import 'package:bbuwifi/providers/app_scope.dart';
import 'package:bbuwifi/ui/theme/theme.dart';
import 'package:bbuwifi/views/shell/app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// 加载子集化的真实字体（Noto Sans SC + MaterialIcons），
/// 保证截图里中文与图标按真实样式渲染。
Future<void> _loadUiFonts() async {
  final uiBytes = File('test/fonts/ui_font.ttf').readAsBytesSync();
  final uiLoader = FontLoader('UiTestFont')
    ..addFont(Future<ByteData>.value(uiBytes.buffer.asByteData()));
  await uiLoader.load();
  final iconBytes = File('test/fonts/icons.otf').readAsBytesSync();
  final iconLoader = FontLoader('MaterialIcons')
    ..addFont(Future<ByteData>.value(iconBytes.buffer.asByteData()));
  await iconLoader.load();
  final monoBytes =
      File('assets/fonts/JetBrainsMono-Regular.ttf').readAsBytesSync();
  final monoLoader = FontLoader('JetBrainsMono')
    ..addFont(Future<ByteData>.value(monoBytes.buffer.asByteData()));
  await monoLoader.load();
}

ThemeData _withUiFont(ThemeData base) => base;

Future<AppController> _pumpApp(
  WidgetTester tester,
  Size size,
  Brightness brightness,
) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final tmp = Directory.systemTemp.createTempSync('giwifi_golden');
  addTearDown(() {
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  final controller = AppController.production(configDirOverride: tmp.path);
  // 仓储读盘是真实 I/O，必须跑在 runAsync 里，否则 fake-async 会死锁。
  await tester.runAsync(controller.load);
  addTearDown(controller.dispose);

  await tester.pumpWidget(
    AppScope(
      controller: controller,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _withUiFont(
          buildTheme(brightness: brightness, fontFamily: 'UiTestFont'),
        ),
        home: const AppShell(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return controller;
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await _loadUiFonts();
  });

  testWidgets('状态页桌面浅色', (tester) async {
    await _pumpApp(tester, const Size(1100, 820), Brightness.light);
    await expectLater(
      find.byType(AppShell),
      matchesGoldenFile('goldens/status_desktop_light.png'),
    );
  });

  testWidgets('状态页桌面深色', (tester) async {
    await _pumpApp(tester, const Size(1100, 820), Brightness.dark);
    await expectLater(
      find.byType(AppShell),
      matchesGoldenFile('goldens/status_desktop_dark.png'),
    );
  });

  testWidgets('状态页手机浅色', (tester) async {
    await _pumpApp(tester, const Size(420, 900), Brightness.light);
    await expectLater(
      find.byType(AppShell),
      matchesGoldenFile('goldens/status_mobile_light.png'),
    );
  });

  testWidgets('状态页手机深色', (tester) async {
    await _pumpApp(tester, const Size(420, 900), Brightness.dark);
    await expectLater(
      find.byType(AppShell),
      matchesGoldenFile('goldens/status_mobile_dark.png'),
    );
  });
}
