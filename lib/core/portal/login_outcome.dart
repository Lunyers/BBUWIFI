/// 一次认证尝试的结局。
///
/// 五个分支互斥；调用方 `switch` 必须穷尽，新增结局时全部调用点编译失败。
/// `success`、`message`、`onlineDuration`、`raw` 是 P1–P2 的过渡成员，
/// P2 结束后改用模式匹配。
sealed class LoginOutcome {
  const LoginOutcome();

  bool get success => this is LoginSuccess;

  String get message;

  String? get onlineDuration => null;

  Map<String, dynamic>? get raw => null;
}

/// 门户确认上线，且 `logout` 页复核通过。
final class LoginSuccess extends LoginOutcome {
  const LoginSuccess({this.onlineDuration, this.raw});

  @override
  final String? onlineDuration;

  @override
  final Map<String, dynamic>? raw;

  @override
  String get message =>
      onlineDuration == null ? '认证成功' : '认证成功，当前在线时长 $onlineDuration';
}

/// 服务器要求确认“更换绑定设备”（resultCode=124）。
final class RebindRequired extends LoginOutcome {
  const RebindRequired({required this.info, this.url, this.raw});

  /// 服务器返回的提示文案，用作换绑确认弹窗正文。
  final String info;

  /// 确认换绑时要 POST 的地址。
  final String? url;

  @override
  final Map<String, dynamic>? raw;

  @override
  String get message => info;
}

/// 服务器要求跳转（resultCode=40）。
final class RedirectRequired extends LoginOutcome {
  const RedirectRequired({
    required this.url,
    required this.message,
    this.raw,
  });

  final String url;

  @override
  final String message;

  @override
  final Map<String, dynamic>? raw;
}

/// 当前设备已在线，账号密码尚未验证。
final class AlreadyOnline extends LoginOutcome {
  const AlreadyOnline({this.message = '当前设备已在线', this.raw});

  @override
  final String message;

  @override
  final Map<String, dynamic>? raw;
}

/// 认证失败、被取消，或门户返回了错误码。
final class LoginFailed extends LoginOutcome {
  const LoginFailed({
    required this.message,
    this.resultCode,
    this.raw,
    this.deviceOnline = false,
  });

  @override
  final String message;

  /// 门户 `resultCode`，非门户错误为 null。
  final String? resultCode;

  /// 失败的只是“这次操作”，设备本身仍在线（例如用户取消下线切换）。
  final bool deviceOnline;

  @override
  final Map<String, dynamic>? raw;
}
