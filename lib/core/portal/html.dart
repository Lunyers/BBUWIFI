/// 极简 HTML 解析：提取 <input type="hidden"> 的 name/value。
/// 登录页只有这一种需要解析的字段，避免引入完整 HTML 解析库。
Map<String, String> parseHiddenInputs(String html) {
  final result = <String, String>{};
  final tagRe = RegExp(r'<input\b[^>]*>', caseSensitive: false);
  for (final m in tagRe.allMatches(html)) {
    final tag = m.group(0)!;
    final type = _readAttr(tag, 'type');
    if (type == null || type.toLowerCase() != 'hidden') continue;
    final name = _readAttr(tag, 'name');
    if (name == null || name.isEmpty) continue;
    result[name] = _readAttr(tag, 'value') ?? '';
  }
  return result;
}

/// 按文档顺序收集表单里同名控件的全部值（隐藏域 + 下拉框）。
///
/// 用来还原 `$(form).serialize()` 的重复键行为：部分校区的登录页同时渲染了
/// `account_type` 隐藏域和下拉框，浏览器会把两个值都提交，服务端取最后一个；
/// 只提交其中一个会被门户判成参数非法。注释掉的模板（`<!-- -->`）不计入，
/// 否则会把未启用的下拉框也算成浏览器会提交的字段。
List<String> parseFieldValues(String html, String name) {
  final clean = html.replaceAll(
    RegExp(r'<!--.*?-->', dotAll: true),
    '',
  );
  final values = <String>[];
  final re = RegExp(
    r'<input\b[^>]*>|<select\b[^>]*>[\s\S]*?</select>',
    caseSensitive: false,
  );
  for (final m in re.allMatches(clean)) {
    final block = m.group(0)!;
    if (block.toLowerCase().startsWith('<input')) {
      final type = _readAttr(block, 'type');
      if (type == null || type.toLowerCase() != 'hidden') continue;
      if (_readAttr(block, 'name') != name) continue;
      values.add(_readAttr(block, 'value') ?? '');
      continue;
    }
    final open = block.substring(0, block.indexOf('>') + 1);
    if (_readAttr(open, 'name') != name) continue;
    values.add(_selectedOptionValue(block) ?? '');
  }
  return values;
}

/// 浏览器提交的下拉框值：`selected` 的选项，没有则取第一个选项。
String? _selectedOptionValue(String select) {
  final optionRe = RegExp(r'<option\b[^>]*>', caseSensitive: false);
  String? first;
  for (final m in optionRe.allMatches(select)) {
    final tag = m.group(0)!;
    final value = _readAttr(tag, 'value') ?? '';
    if (RegExp(r'\bselected\b', caseSensitive: false).hasMatch(tag)) {
      return value;
    }
    first ??= value;
  }
  return first;
}

String? _readAttr(String tag, String name) {
  final re = RegExp(
    '$name\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\'|([^\\s>]+))',
    caseSensitive: false,
  );
  final m = re.firstMatch(tag);
  if (m == null) return null;
  return m.group(1) ?? m.group(2) ?? m.group(3);
}
