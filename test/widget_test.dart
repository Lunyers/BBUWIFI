import 'dart:io';

import 'package:bbuwifi/main.dart';
import 'package:bbuwifi/providers/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('主界面渲染冒烟测试', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tmp = Directory.systemTemp.createTempSync('giwifi_widget_test');
    final controller = AppController.production(configDirOverride: tmp.path);
    // 仓储读盘是真实 I/O，必须跑在 runAsync 里，否则 fake-async 会死锁。
    await tester.runAsync(controller.load);
    addTearDown(() {
      controller.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    await tester.pumpWidget(GiWiFiApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.text('BBUWIFI'), findsOneWidget);
    expect(find.text('一键认证'), findsOneWidget);
    expect(find.text('检查状态'), findsOneWidget);
    expect(find.text('最近记录'), findsOneWidget);
    expect(find.text('当前设备'), findsOneWidget);

    // 五种设备预设全部渲染（安卓平板预设已移除）
    for (final label in ['电脑', '安卓手机', 'iPhone', 'iPad', '自定义']) {
      expect(find.text(label), findsWidgets, reason: '缺少设备选项：$label');
    }
    expect(find.text('安卓平板'), findsNothing);

    // 侧栏三个入口
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('记录'), findsWidgets);
  });

  testWidgets('设置页可进入并渲染全部分组', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tmp = Directory.systemTemp.createTempSync('giwifi_widget_test3');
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

    await tester.tap(find.text('设置'));
    await tester.pumpAndSettle();

    for (final label in ['账号', '认证设备', '网络', '外观', '关于']) {
      expect(find.text(label), findsWidgets, reason: '缺少设置分组：$label');
    }
    expect(find.text('保存'), findsOneWidget);
  });

  testWidgets('在线检测：无网络时给出友好提示', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final tmp = Directory.systemTemp.createTempSync('giwifi_widget_test2');
    final controller = AppController.production(configDirOverride: tmp.path);
    // 仓储读盘是真实 I/O，必须跑在 runAsync 里，否则 fake-async 会死锁。
    await tester.runAsync(controller.load);
    addTearDown(() {
      controller.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    await tester.pumpWidget(GiWiFiApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('检查状态'));
    await tester.pumpAndSettle();

    expect(find.text('状态未知（可能不在校园网）'), findsOneWidget);
    expect(find.text('状态未知'), findsOneWidget);
  });
}
