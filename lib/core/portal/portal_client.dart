import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../common/cancel_token.dart';
import '../../common/errors.dart';
import '../aes.dart';
import 'form.dart';
import 'html.dart';
import 'login_outcome.dart';
import 'online_status.dart';

/// GiWiFi gportal 的 HTTP 会话层。
///
/// 负责 Cookie 会话、跟随重定向、取消与异常归一化；认证流程（重试、换绑冷却、
/// 用户确认回调）留在 AuthService。整个会话复用同一个 HttpClient，与浏览器
/// 行为保持一致。
class PortalClient {
  PortalClient({
    required this.baseUrl,
    required this.wlanAcName,
    this.timeout = const Duration(seconds: 10),
    this.verifyInterval = const Duration(seconds: 2),
    CancelToken? cancelToken,
  }) : cancelToken = cancelToken ?? CancelToken() {
    this.cancelToken.onCancel(close);
  }

  static const String kLoginPath = '/gportal/web/login';
  static const String kLogoutPath = '/gportal/web/logout';
  static const String kLoginActionPath = '/gportal/Web/loginAction';
  static const String kLogoutActionPath = '/gportal/Web/logoutAction';

  final String baseUrl;
  final String wlanAcName;
  final Duration timeout;

  /// status=1 后轮询 logout 页确认上线的时间间隔。
  final Duration verifyInterval;
  final CancelToken cancelToken;

  HttpClient? _session;

  /// 相对路径/绝对 URL 统一解析。
  String abs(String pathOrUrl) =>
      Uri.parse(baseUrl).resolve(pathOrUrl).toString();

  /// 关闭会话。取消认证时由 [CancelToken] 回调，调用方无需关心平台差异。
  void close() {
    _session?.close(force: true);
    _session = null;
  }

  HttpClient get _http => _session ??= HttpClient();

  // ================= 页面与动作 =================

  /// 拉取登录页 HTML。
  ///
  /// 门户对移动端 UA 返回的首页不含登录表单（页面 JS 会跳转到
  /// `?is_mobile=1&pagetype=login&logintype=1` 才渲染表单），
  /// 这里按浏览器最终行为依次尝试，只认带密码框的登录表单页；
  /// 连接级别的失败（不可达/超时）直接上抛：所有 URL 都指向同一个门户，
  /// 换参数不可能通，继续试只会让断网时的等待从 10 秒变成几十秒。
  Future<String> fetchLoginPage(String userAgent) async {
    final acName = Uri.encodeQueryComponent(wlanAcName.trim());
    final urls = <String>[
      '$baseUrl$kLoginPath?wlanacname=$acName',
      '$baseUrl$kLoginPath?wlanacname=$acName&is_mobile=1&pagetype=login&logintype=1',
      '$baseUrl$kLoginPath',
      '$baseUrl$kLoginPath?is_mobile=1&pagetype=login&logintype=1',
    ];
    Object? lastError;
    String? firstPage;
    for (final url in urls) {
      try {
        final html = await getText(url, userAgent);
        firstPage ??= html;
        if (_hasPasswordInput(html)) return html;
      } on AuthCancelledException {
        rethrow;
      } on PortalUnreachable {
        if (firstPage != null) break;
        rethrow;
      } on PortalTimeout {
        if (firstPage != null) break;
        rethrow;
      } catch (e) {
        lastError = e;
      }
    }
    if (firstPage != null) return firstPage;
    if (lastError != null) throw lastError;
    throw const PortalUnreachable();
  }

  /// 单次“拉登录页 -> 加密 -> 提交”并解析服务器返回。
  Future<LoginOutcome> submitCredentials({
    required String username,
    required String password,
    required String userAgent,
    required String accountType,
  }) async {
    final html = await fetchLoginPage(userAgent);

    if (!_hasPasswordInput(html)) {
      // 移动端在线首页无表单，且页面 JS 模板里带“logout/online_duration”
      // 等字样，不能用文本提示判断在线，只能以 logout 页的 si 为准。
      if (await hasActiveSession(userAgent)) {
        // 已在线不代表账号密码验证通过：绝不能当作“认证成功”返回，
        // 是否切换设备由上层决定。
        return const AlreadyOnline();
      }
      return const LoginFailed(
        message: '响应不是登录页（可能已在线，或未连接校园网）',
      );
    }

    // PC 端设备已在线时，登录页仍渲染表单，不能仅凭表单判断状态；
    // 实测在线时门户对任意密码都直接返回 status=1（旧会话），
    // 只有 logout 页是否下发 si 才是可靠的在线信号。
    if (await hasActiveSession(userAgent)) {
      return const AlreadyOnline();
    }

    final hidden = parseHiddenInputs(html);
    final iv = hidden['iv'] ?? '';
    final sign = hidden['sign'] ?? '';
    if (iv.isEmpty) {
      return const LoginFailed(
        message: '登录页缺少 iv 参数，门户页面结构可能已变化',
      );
    }
    if (sign.isEmpty) {
      return const LoginFailed(
        message: '登录页缺少 sign 参数，门户页面结构可能已变化',
      );
    }

    final fields = <String, String>{
      'sign': sign,
      'sta_vlan': hidden['sta_vlan'] ?? '',
      'sta_port': hidden['sta_port'] ?? '',
      'sta_ip': hidden['sta_ip'] ?? '',
      'nas_ip': hidden['nas_ip'] ?? '',
      'nas_name': hidden['nas_name'] ?? '',
      'last_url': hidden['last_url'] ?? '',
      'request_ip': hidden['request_ip'] ?? '',
      'device_mode': hidden['device_mode'] ?? '',
      'device_type': hidden['device_type'] ?? '1',
      'device_os_type': hidden['device_os_type'] ?? '3',
      'is_mobile': hidden['is_mobile'] ?? '0',
      'iv': iv,
      'login_type': hidden['login_type'] ?? '1',
      'account_type': accountType,
      'user_account': username,
      'user_password': password,
    };

    // 页面可能同时渲染 account_type 隐藏域与下拉框，浏览器会把两个值都提交
    // （服务端取最后一个）。只发一个值会被部分校区的门户判成参数非法。
    var accountTypes = parseFieldValues(html, 'account_type');
    if (accountTypes.isEmpty) accountTypes = <String>[accountType];

    final formStr = buildFormString(fields, accountTypes: accountTypes);
    final data = aesCbcZeroPadEncrypt(formStr, kGiWifiAesKey, iv);

    final body = await postText(
      '$baseUrl$kLoginActionPath',
      userAgent,
      body: 'data=${Uri.encodeComponent(data)}'
          '&iv=${Uri.encodeComponent(iv)}',
    );

    return _parseLoginResponse(body);
  }

  /// 解析 loginAction 的 JSON 响应。
  LoginOutcome _parseLoginResponse(String body) {
    Map<String, dynamic> json;
    try {
      json = jsonDecode(body) as Map<String, dynamic>;
    } catch (_) {
      final preview = body.length > 120 ? body.substring(0, 120) : body;
      return LoginFailed(message: '服务器响应解析失败：$preview');
    }

    final status = json['status'];
    final info = json['info']?.toString() ?? '未知响应';
    if (status == 1) {
      return LoginSuccess(raw: json);
    }
    if (status == 0) {
      final data = json['data'];
      if (data is Map) {
        final code = data['resultCode']?.toString();
        final resultData = data['resultData']?.toString();
        switch (code) {
          case '124':
            return RebindRequired(info: info, url: resultData, raw: json);
          case '40':
            return RedirectRequired(
              url: resultData ?? '',
              message: info,
              raw: json,
            );
          case '114':
            return LoginFailed(
              message: '账号需要先设置密码，请到网页端操作：$info',
              resultCode: code,
              raw: json,
            );
          case '152':
            return LoginFailed(
              message: '账号需要修改密码，请到网页端操作：$info',
              resultCode: code,
              raw: json,
            );
          default:
            return LoginFailed(message: info, resultCode: code, raw: json);
        }
      }
      // 有的校区只给数字 data（例如 102 = 操作过于频繁），不带 resultCode。
      final dataCode = data is num || data is String ? data.toString() : null;
      return LoginFailed(message: info, resultCode: dataCode, raw: json);
    }
    return LoginFailed(
      message: '未知响应：${json.toString()}',
      raw: json,
    );
  }

  /// 提交换绑确认（与门户页一致的：POST 到 resultData，body 为空）。
  Future<void> confirmRebind(String url, String userAgent) async {
    if (url.isEmpty) {
      throw const FormatException('换绑地址为空');
    }
    await postText(
      abs(url),
      userAgent,
      body: '',
      contentType: 'application/x-www-form-urlencoded; charset=UTF-8',
    );
  }

  /// 复核设备是否真实上线：请求 logout 页。
  /// 实测：logout 页带 si 隐藏域即在线；带密码框即离线。
  Future<OnlineStatus> verifyOnline(String userAgent) async {
    // 换绑/正常认证后门户异步放行（约 2~5 秒），轮询等待上线。
    // 中途判出 offline 也不能提前结束：放行未完成时移动端登录页仍是表单，
    // 第二判据会给出 offline，提前返回会把成功认证误判成未上线。
    var last = OnlineStatus.unknown;
    for (var i = 0; i < 6; i++) {
      try {
        final status = await _probeOnline(userAgent);
        last = status;
        if (status == OnlineStatus.online) return status;
      } catch (_) {
        // 单次失败继续轮询
      }
      if (i < 5) await _sleep(verifyInterval);
    }
    return last;
  }

  /// 当前设备是否已有在线会话（门户只在下发 si 时表示在线）。
  Future<bool> hasActiveSession(String userAgent) async {
    try {
      return await _probeOnline(userAgent) == OnlineStatus.online;
    } catch (_) {
      return false;
    }
  }

  bool _hasSiInput(String html) => RegExp(
        r'name\s*=\s*["\x27]?si\s*["\x27>\s]',
        caseSensitive: false,
      ).hasMatch(html);

  /// 认证成功后查询在线时长（HH:MM:SS）；离线或解析失败返回 null。
  Future<String?> fetchOnlineDuration(String userAgent) async {
    try {
      final html = await getText('$baseUrl$kLogoutPath', userAgent);
      if (_hasPasswordInput(html)) return null;
      final match =
          RegExp(r'data-timestamp=["\x27]?(\d{10})').firstMatch(html) ??
              RegExp(
                r'start\s*=\s*["\x27]?(\d{10})["\x27]?',
              ).firstMatch(html);
      if (match == null) return null;
      final start = int.tryParse(match.group(1)!);
      if (start == null) return null;
      final elapsed = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(start * 1000),
      );
      if (elapsed.isNegative) return null;
      final h = elapsed.inHours.toString().padLeft(2, '0');
      final m = (elapsed.inMinutes % 60).toString().padLeft(2, '0');
      final s = (elapsed.inSeconds % 60).toString().padLeft(2, '0');
      return '$h:$m:$s';
    } catch (_) {
      return null;
    }
  }

  /// 当前设备在线状态。
  /// 登录页在 PC 端无论在线与否都渲染表单，不能作为依据；
  /// 以 logout 页是否下发 si 为准确信号。
  Future<OnlineStatus> checkOnline(String userAgent) async {
    try {
      return await _probeOnline(userAgent);
    } catch (_) {
      return OnlineStatus.unknown;
    }
  }

  /// 在线探测：先看 logout 页，判不出来再看移动端登录页。
  ///
  /// 第二判据的必要性：部分校区的 logout 页对未认证请求只回一段
  /// “错误 3A不在线! / 认证中”之类的纯文本（无 si 也无密码框），
  /// 单看它永远是 unknown，会把 status=1 的成功认证误判成未上线。
  /// 移动端登录页在线时不渲染密码框（并带 si），离线时就是登录表单。
  Future<OnlineStatus> _probeOnline(String userAgent) async {
    OnlineStatus? logoutStatus;
    try {
      final html = await getText('$baseUrl$kLogoutPath', userAgent);
      logoutStatus = _classifyPage(html);
      if (logoutStatus != OnlineStatus.unknown) return logoutStatus;
    } catch (_) {
      // 交给第二判据
    }
    try {
      final acName = Uri.encodeQueryComponent(wlanAcName.trim());
      final html = await getText(
        '$baseUrl$kLoginPath?wlanacname=$acName'
        '&is_mobile=1&pagetype=login&logintype=1',
        userAgent,
      );
      final status = _classifyPage(html);
      if (status != OnlineStatus.unknown) return status;
    } catch (_) {
      // 探测失败按未知处理
    }
    return logoutStatus ?? OnlineStatus.unknown;
  }

  /// 页面判读：si 隐藏域即在线，密码框即离线，其余交给第二判据。
  OnlineStatus _classifyPage(String html) {
    if (_hasSiInput(html)) return OnlineStatus.online;
    if (_hasPasswordInput(html)) return OnlineStatus.offline;
    return OnlineStatus.unknown;
  }

  /// 注销当前在线设备（取 logout 页的 si 后 POST logoutAction）。
  /// 返回 true 表示门户确认“下线成功”（status=1）。
  Future<bool> logout(String userAgent) async {
    try {
      var hidden = parseHiddenInputs(
        await getText('$baseUrl$kLogoutPath', userAgent),
      );
      if ((hidden['si'] ?? '').isEmpty) {
        // logout 页没下发 si 时，移动端登录页在在线状态下也会带下线表单。
        final acName = Uri.encodeQueryComponent(wlanAcName.trim());
        hidden = parseHiddenInputs(
          await getText(
            '$baseUrl$kLoginPath?wlanacname=$acName'
            '&is_mobile=1&pagetype=login&logintype=1',
            userAgent,
          ),
        );
      }
      final si = hidden['si'] ?? '';
      if (si.isEmpty) return false;
      final body = await postText(
        '$baseUrl$kLogoutActionPath',
        userAgent,
        body: 'si=${Uri.encodeComponent(si)}',
      );
      final json = jsonDecode(body) as Map<String, dynamic>;
      return json['status'] == 1;
    } catch (_) {
      return false;
    }
  }

  // ================= HTTP 基础（会话复用 + 跟随重定向） =================

  Future<String> getText(
    String url,
    String userAgent, {
    int maxRedirects = 5,
  }) {
    return _guard(
      () => _getText(url, userAgent, maxRedirects: maxRedirects),
    );
  }

  Future<String> postText(
    String url,
    String userAgent, {
    required String body,
    String contentType = 'application/x-www-form-urlencoded; charset=UTF-8',
    int maxRedirects = 5,
  }) {
    return _guard(
      () => _postText(
        url,
        userAgent,
        body: body,
        contentType: contentType,
        maxRedirects: maxRedirects,
      ),
    );
  }

  /// 把底层异常归一成 [PortalException]，界面只需读 `userFacingMessage`。
  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PortalException {
      rethrow;
    } on AuthCancelledException {
      rethrow;
    } on SocketException {
      throw const PortalUnreachable();
    } on TimeoutException {
      throw const PortalTimeout();
    } on HttpException {
      if (cancelToken.isCancelled) throw const AuthCancelledException();
      throw const PortalUnreachable();
    }
  }

  Future<String> _getText(
    String url,
    String userAgent, {
    int maxRedirects = 5,
  }) async {
    var current = url;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      cancelToken.throwIfCancelled();
      final req = await _http.getUrl(Uri.parse(current)).timeout(timeout);
      req.headers.set(HttpHeaders.userAgentHeader, userAgent);
      req.headers.set(
        HttpHeaders.acceptHeader,
        'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
      );
      final resp = await req.close().timeout(timeout);
      cancelToken.throwIfCancelled();
      final location = resp.headers.value(HttpHeaders.locationHeader);
      if (resp.isRedirect && location != null) {
        await resp.drain<void>();
        current = Uri.parse(current).resolve(location).toString();
        continue;
      }
      if (resp.statusCode >= 400) {
        await resp.drain<void>();
        throw PortalHttpStatus(resp.statusCode);
      }
      final bytes = await resp
          .fold<List<int>>(<int>[], (all, chunk) => all..addAll(chunk));
      cancelToken.throwIfCancelled();
      return utf8.decode(bytes);
    }
    throw const PortalProtocolChanged('重定向次数过多');
  }

  Future<String> _postText(
    String url,
    String userAgent, {
    required String body,
    String contentType = 'application/x-www-form-urlencoded; charset=UTF-8',
    int maxRedirects = 5,
  }) async {
    var current = url;
    var payload = body;
    var useGet = false;
    for (var hop = 0; hop <= maxRedirects; hop++) {
      cancelToken.throwIfCancelled();
      final uri = Uri.parse(current);
      final req = await (useGet ? _http.getUrl(uri) : _http.postUrl(uri))
          .timeout(timeout);
      req.headers.set(HttpHeaders.userAgentHeader, userAgent);
      req.headers.set('X-Requested-With', 'XMLHttpRequest');
      req.headers.set(
        HttpHeaders.acceptHeader,
        'application/json, text/javascript, */*; q=0.01',
      );
      if (!useGet) {
        req.headers.contentType = ContentType.parse(contentType);
        req.write(payload);
      }
      final resp = await req.close().timeout(timeout);
      cancelToken.throwIfCancelled();
      final location = resp.headers.value(HttpHeaders.locationHeader);
      if (resp.isRedirect && location != null) {
        await resp.drain<void>();
        current = uri.resolve(location).toString();
        // 浏览器语义：POST 收到 301/302/303 后改为 GET
        if (resp.statusCode == 301 ||
            resp.statusCode == 302 ||
            resp.statusCode == 303) {
          useGet = true;
          payload = '';
        }
        continue;
      }
      final text = await utf8.decodeStream(resp);
      cancelToken.throwIfCancelled();
      return text;
    }
    throw const PortalProtocolChanged('重定向次数过多');
  }

  bool _hasPasswordInput(String html) => RegExp(
        r'type\s*=\s*["\x27]?password',
        caseSensitive: false,
      ).hasMatch(html);

  /// 可被 [CancelToken] 打断的等待。
  Future<void> _sleep(Duration duration) async {
    final end = DateTime.now().add(duration);
    while (DateTime.now().isBefore(end)) {
      cancelToken.throwIfCancelled();
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }
}
