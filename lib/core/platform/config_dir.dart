import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 应用配置目录。
///
/// Windows 优先沿用 `%APPDATA%`，其他平台使用系统应用支持目录，
/// 确保 Android 写入应用自己的持久化沙盒。本文件是仓库里唯一引用
/// `path_provider` 的地方，业务代码不得直接依赖该插件。
Future<String> configDir({String? override}) async {
  if (override != null && override.isNotEmpty) return override;

  final appData = Platform.environment['APPDATA'];
  if (Platform.isWindows && appData != null && appData.isNotEmpty) {
    return '$appData${Platform.pathSeparator}bbuwifi';
  }

  final supportDir = await getApplicationSupportDirectory();
  return '${supportDir.path}${Platform.pathSeparator}bbuwifi';
}
