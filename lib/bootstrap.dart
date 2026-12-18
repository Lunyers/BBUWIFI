import 'package:flutter/widgets.dart';

import 'app.dart';
import 'providers/app_controller.dart';

/// 应用启动：装配状态层、读一次本机配置，再挂载界面。
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController.production();
  await controller.load();
  await controller.loadWallpaperColor();
  runApp(GiWiFiApp(controller: controller));
}
