import 'dart:async';
import 'dart:io';

import 'package:bbuwifi/common/errors.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('已知门户异常原样透出文案', () {
    expect(
      userFacingMessage(const PortalUnreachable()),
      '无法连接认证服务器，请确认已连接校园网 WiFi',
    );
    expect(
      userFacingMessage(const PortalTimeout()),
      '连接认证服务器超时，请稍后重试',
    );
    expect(
      userFacingMessage(const PortalHttpStatus(502)),
      '认证服务器返回 HTTP 502',
    );
    expect(
      userFacingMessage(const PortalProtocolChanged('缺少 iv')),
      '门户页面结构可能已变化：缺少 iv',
    );
    expect(userFacingMessage(const LoginRejected('152', '需要改密')), '需要改密');
  });

  test('底层网络异常映射为同一句话', () {
    expect(
      userFacingMessage(const SocketException('failed')),
      '无法连接认证服务器，请确认已连接校园网 WiFi',
    );
    expect(
      userFacingMessage(TimeoutException('slow')),
      '连接认证服务器超时，请稍后重试',
    );
  });

  test('取消与未知异常', () {
    expect(userFacingMessage(const AuthCancelledException()), '认证已停止');
    expect(userFacingMessage(StateError('boom')), '请求异常：Bad state: boom');
  });
}
