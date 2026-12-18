import 'dart:io';

import 'package:bbuwifi/main.dart';
import 'package:bbuwifi/providers/app_controller.dart';
import 'package:bbuwifi/views/shell/app_bottom_nav.dart';
import 'package:bbuwifi/views/shell/app_sidebar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pumpAt(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final tmp = Directory.systemTemp.createTempSync('giwifi_breakpoint');
  final controller = AppController.production(configDirOverride: tmp.path);
  await tester.runAsync(controller.load);
  addTearDown(() {
    controller.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  await tester.pumpWidget(GiWiFiApp(controller: controller));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('599：底部导航', (tester) async {
    await _pumpAt(tester, 599);
    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);
  });

  testWidgets('600：底部导航', (tester) async {
    await _pumpAt(tester, 600);
    expect(find.byType(AppBottomNav), findsOneWidget);
    expect(find.byType(AppSidebar), findsNothing);
  });

  testWidgets('601：紧凑侧栏', (tester) async {
    await _pumpAt(tester, 601);
    expect(find.byType(AppBottomNav), findsNothing);
    final sidebar = tester.widget<AppSidebar>(find.byType(AppSidebar));
    expect(sidebar.compact, isTrue);
  });

  testWidgets('840：紧凑侧栏', (tester) async {
    await _pumpAt(tester, 840);
    final sidebar = tester.widget<AppSidebar>(find.byType(AppSidebar));
    expect(sidebar.compact, isTrue);
  });

  testWidgets('841：完整侧栏', (tester) async {
    await _pumpAt(tester, 841);
    expect(find.byType(AppBottomNav), findsNothing);
    final sidebar = tester.widget<AppSidebar>(find.byType(AppSidebar));
    expect(sidebar.compact, isFalse);
    expect(find.text('BBUWIFI'), findsOneWidget);
  });
}
