/// 与门户页登录表单一致的字段顺序。
const List<String> kFormFieldOrder = <String>[
  'sign',
  'sta_vlan',
  'sta_port',
  'sta_ip',
  'nas_ip',
  'nas_name',
  'last_url',
  'request_ip',
  'device_mode',
  'device_type',
  'device_os_type',
  'is_mobile',
  'iv',
  'login_type',
  'account_type',
  'user_account',
  'user_password',
];

/// 序列化为 key1=val1&key2=val2&...。
///
/// 编码规则与 Python `requests.utils.quote(s, safe='')` 一致：
/// 保留 A-Za-z0-9-._~，其余字符百分号编码。
///
/// [accountTypes] 非空时按页面原样提交多个 `account_type`（浏览器
/// `$(form).serialize()` 会同时带上隐藏域与下拉框两个同名值），
/// 为空时退回 [fields] 里的单值。
String buildFormString(
  Map<String, String> fields, {
  List<String>? accountTypes,
}) {
  final parts = <String>[];
  for (final key in kFormFieldOrder) {
    final encodedKey = Uri.encodeComponent(key);
    if (key == 'account_type' &&
        accountTypes != null &&
        accountTypes.isNotEmpty) {
      for (final value in accountTypes) {
        parts.add('$encodedKey=${Uri.encodeComponent(value)}');
      }
      continue;
    }
    parts.add('$encodedKey=${Uri.encodeComponent(fields[key] ?? '')}');
  }
  return parts.join('&');
}
