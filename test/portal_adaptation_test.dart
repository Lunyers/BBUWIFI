import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:giwifi_ua_switcher/core/aes.dart';
import 'package:giwifi_ua_switcher/core/auth_service.dart';
import 'package:giwifi_ua_switcher/core/portal/form.dart';

/// 蚌埠学院门户（BBXYM8）的真实页面特征：登录表单里同时有 account_type
/// 隐藏域与一个未被注释的下拉框，浏览器会按顺序把两个值都提交。
const String _sign = 'sig123';
const String _iv = '0123456789abcdef';

String _bbxyPage({bool online = false}) => '''
<html><body>
<form id="loginForm">
<input type="hidden" name="sign" value="$_sign">
<input type="hidden" name="sta_ip" value="10.0.0.5">
<input type="hidden" name="iv" value="$_iv">
<input type="hidden" name="login_type" value="1">
<input type="hidden" name="account_type" id="account_type" value="2">
<select name="account_type" id="account_type">
  <option value="3">教工号</option>
</select>
<input type="password" name="user_password">
</form>
${online ? '<input type="hidden" name="si" value="sess1">' : ''}
</body></html>
''';

/// 部分校区的 logout 页对未认证请求只回一句“3A不在线”，既无 si 也无密码框。
const String _notOnlineText = '<html>错误 3A不在线!</html>';

void main() {
  test('account_type：按页面顺序提交隐藏域与下拉框两个值', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    var posted = '';
    var online = false;

    server.listen((req) async {
      final path = req.uri.path;
      if (path == '/gportal/web/login') {
        req.response.headers.contentType = ContentType.html;
        req.response.write(_bbxyPage());
      } else if (path == '/gportal/web/logout') {
        req.response.write(online ? _bbxyPage(online: true) : _notOnlineText);
      } else if (path == '/gportal/Web/loginAction') {
        posted = await utf8.decoder.bind(req).join();
        online = true;
        req.response.write(jsonEncode(<String, dynamic>{
          'status': 1,
          'info': '认证成功',
          'data': <String, dynamic>{},
        }));
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final auth = AuthService(
      baseUrl: base,
      verifyInterval: const Duration(milliseconds: 20),
    );
    final result = await auth.login(
      username: 'u1',
      password: 'p1',
      userAgent: 'UA',
    );
    await server.close(force: true);

    expect(result.success, isTrue);
    expect(posted, isNotEmpty);

    final expectedForm = buildFormString(
      <String, String>{
        'sign': _sign,
        'sta_ip': '10.0.0.5',
        'device_type': '1',
        'device_os_type': '3',
        'is_mobile': '0',
        'iv': _iv,
        'login_type': '1',
        'account_type': '2',
        'user_account': 'u1',
        'user_password': 'p1',
      },
      accountTypes: <String>['2', '3'],
    );
    final form = Uri.splitQueryString(posted);
    expect(form['iv'], _iv);
    expect(
      form['data'],
      aesCbcZeroPadEncrypt(expectedForm, kGiWifiAesKey, _iv),
    );
  });

  test('在线判据二：logout 页只回“3A不在线”时看移动端登录页的 si', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    var online = false;

    server.listen((req) async {
      final path = req.uri.path;
      final query = req.uri.query;
      if (path == '/gportal/web/login') {
        req.response.headers.contentType = ContentType.html;
        if (online && query.contains('pagetype=login')) {
          // 在线时移动端登录页不渲染密码框，改为带 si 的下线表单。
          req.response.write(_bbxyPage(online: true));
        } else {
          req.response.write(_bbxyPage());
        }
      } else if (path == '/gportal/web/logout') {
        req.response.headers.contentType = ContentType.html;
        req.response.write(_notOnlineText);
      } else if (path == '/gportal/Web/loginAction') {
        online = true;
        req.response.write(jsonEncode(<String, dynamic>{
          'status': 1,
          'info': '认证成功',
          'data': <String, dynamic>{},
        }));
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final auth = AuthService(
      baseUrl: base,
      verifyInterval: const Duration(milliseconds: 20),
    );
    final result = await auth.login(
      username: 'u1',
      password: 'p1',
      userAgent: 'UA',
    );
    final status = await auth.checkOnline('UA');
    await server.close(force: true);

    expect(result.success, isTrue);
    expect(status, OnlineStatus.online);
  });

  test('门户无表单可用时按 4 个候选地址尝试，不带 10.0.0.1 调试参数', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    final queries = <String>[];

    server.listen((req) async {
      if (req.uri.path == '/gportal/web/login') {
        queries.add(req.uri.query);
        req.response.headers.contentType = ContentType.html;
        req.response.write('<html><body>无表单页面</body></html>');
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final auth = AuthService(baseUrl: base);
    final result = await auth.login(
      username: 'u1',
      password: 'p1',
      userAgent: 'UA',
    );
    await server.close(force: true);

    expect(result.success, isFalse);
    // 4 个候选地址 + hasActiveSession 的第二判据（移动端登录页）各一次
    expect(queries, hasLength(5));
    expect(queries.any((q) => q.contains('wlanuserip')), isFalse);
  });

  test('限流按数字错误码 102 识别，冷却后自动重试', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    var loginPosts = 0;
    var online = false;

    server.listen((req) async {
      final path = req.uri.path;
      if (path == '/gportal/web/login') {
        req.response.headers.contentType = ContentType.html;
        req.response.write(_bbxyPage());
      } else if (path == '/gportal/Web/loginAction') {
        loginPosts++;
        if (loginPosts == 1) {
          req.response.write(jsonEncode(<String, dynamic>{
            'status': 0,
            'data': 102,
            'info': 'too many requests',
          }));
        } else {
          online = true;
          req.response.write(jsonEncode(<String, dynamic>{
            'status': 1,
            'info': '认证成功',
            'data': <String, dynamic>{},
          }));
        }
      } else if (path == '/gportal/web/logout') {
        req.response.headers.contentType = ContentType.html;
        req.response.write(online ? _bbxyPage(online: true) : _notOnlineText);
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final auth = AuthService(
      baseUrl: base,
      portalCooldown: const Duration(milliseconds: 100),
      verifyInterval: const Duration(milliseconds: 20),
    );
    final result = await auth.login(
      username: 'u1',
      password: 'p1',
      userAgent: 'UA',
    );
    await server.close(force: true);

    expect(result.success, isTrue);
    expect(loginPosts, 2);
  });

  test('只下线：取 logout 页 si 后 POST logoutAction', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final base = 'http://127.0.0.1:${server.port}';
    var logoutPosts = 0;

    server.listen((req) async {
      if (req.uri.path == '/gportal/web/logout') {
        req.response.headers.contentType = ContentType.html;
        req.response.write(_bbxyPage(online: true));
      } else if (req.uri.path == '/gportal/Web/logoutAction') {
        logoutPosts++;
        req.response.write(jsonEncode(<String, dynamic>{'status': 1}));
      } else {
        req.response.statusCode = 404;
      }
      await req.response.close();
    });

    final auth = AuthService(baseUrl: base);
    final ok = await auth.logout('UA');
    await server.close(force: true);

    expect(ok, isTrue);
    expect(logoutPosts, 1);
  });
}
