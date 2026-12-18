import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:giwifi_ua_switcher/core/platform/secret_store.dart';

void main() {
  test('加密后能解回明文，明文不进磁盘', () {
    final stored = encryptSecret('185311');
    if (Platform.isWindows) {
      expect(stored, startsWith('dpapi:'));
      expect(stored, isNot(contains('185311')));
    } else {
      // 非 Windows 平台退回明文，行为与旧版本一致。
      expect(stored, '185311');
    }
    expect(decryptSecret(stored), '185311');
  });

  test('空值与旧明文兼容', () {
    expect(encryptSecret(''), '');
    expect(decryptSecret(''), '');
    expect(decryptSecret('185311'), '185311');
  });

  test('密文损坏时当作没有密码', () {
    if (!Platform.isWindows) return;
    expect(decryptSecret('dpapi:not-base64!!'), '');
    expect(decryptSecret('dpapi:AAAA'), '');
  });
}
