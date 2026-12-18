import 'package:flutter_test/flutter_test.dart';

import 'package:giwifi_ua_switcher/common/formatting.dart';

void main() {
  test('日志时间固定宽度补零', () {
    final time = DateTime(2026, 3, 7, 9, 5, 4);
    expect(formatLogTime(time), '03-07 09:05:04');
  });

  test('时钟只保留时分秒', () {
    final time = DateTime(2026, 12, 31, 23, 59, 0);
    expect(formatClock(time), '23:59:00');
  });

  test('normalizeBaseUrl 补 scheme 并去掉末尾斜杠', () {
    expect(normalizeBaseUrl('1.1.3.3'), 'http://1.1.3.3');
    expect(normalizeBaseUrl(' http://1.1.3.3/ '), 'http://1.1.3.3');
    expect(normalizeBaseUrl('https://wifi.example.edu.cn///'),
        'https://wifi.example.edu.cn');
    expect(normalizeBaseUrl(''), '');
  });

  test('sanitizeDiagnostic 打码敏感字段并截断', () {
    final raw = <String, dynamic>{
      'status': 0,
      'info': 'AUTH_ERR_DENY',
      'data': 0,
      'sign': 'abc',
      'si': 'sess',
    };
    final text = sanitizeDiagnostic(raw);
    expect(text, contains('"status":0'));
    expect(text, contains('AUTH_ERR_DENY'));
    expect(text, contains('"sign":"***"'));
    expect(text, contains('"si":"***"'));
    expect(text, isNot(contains('abc')));
    expect(sanitizeDiagnostic(raw, maxLength: 10).endsWith('…'), isTrue);
    expect(sanitizeDiagnostic(null), isEmpty);
  });
}
