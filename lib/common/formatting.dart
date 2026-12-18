import 'dart:convert';

/// 日志与协议值的时间格式（本地时区）。
String formatLogTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}

/// 只给「当前时刻」用的短时钟。
String formatClock(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
}

/// 归一化门户地址：补 scheme、去首尾空白与末尾斜杠。
///
/// 手输 `1.1.3.3` 或缺 scheme 时 `Uri.parse` 会把首段当路径，
/// 拼接出来的登录地址整条失效，且报错信息看不出原因。
String normalizeBaseUrl(String raw) {
  var value = raw.trim();
  if (value.isEmpty) return value;
  if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9+.\-]*://').hasMatch(value)) {
    value = 'http://$value';
  }
  while (value.endsWith('/')) {
    value = value.substring(0, value.length - 1);
  }
  return value;
}

/// 会泄漏凭据或会话的门户字段，写日志前统一打码。
const Set<String> _kSensitiveKeys = <String>{
  'sign',
  'si',
  'iv',
  'aid',
  'sid',
  'token',
  'cookie',
  'password',
  'user_password',
  'user_password_old',
  'user_password_new',
};

/// 把门户原始响应压成一行可入库的诊断串：敏感字段打码并截断。
///
/// 只保留排查需要的错误码与提示，避免把 sign / si / 密码写进 settings.json。
String sanitizeDiagnostic(Object? raw, {int maxLength = 400}) {
  if (raw == null) return '';
  Object? masked;
  if (raw is Map) {
    final copy = <String, Object?>{};
    raw.forEach((key, value) {
      final name = '$key';
      copy[name] = _kSensitiveKeys.contains(name.toLowerCase()) ? '***' : value;
    });
    masked = copy;
  } else {
    masked = raw;
  }
  final text = masked is String ? masked : jsonEncode(masked);
  return text.length > maxLength ? '${text.substring(0, maxLength)}…' : text;
}
