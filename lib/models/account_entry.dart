/// 一个保存在本机的上网账号。
///
/// 列表按添加顺序保存；当前生效的账号是 `Settings.username/password`，
/// 两者保持一致（保存设置时会把当前账号并入列表）。
class AccountEntry {
  const AccountEntry({required this.username, required this.password});

  final String username;
  final String password;

  Map<String, Object?> toJson() => <String, Object?>{
        'username': username,
        'password': password,
      };

  /// 容错解析：脏数据返回 null，由调用方跳过。
  static AccountEntry? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final username = raw['username'];
    if (username is! String || username.trim().isEmpty) return null;
    final password = raw['password'];
    return AccountEntry(
      username: username.trim(),
      password: password is String ? password : '',
    );
  }

  @override
  bool operator ==(Object other) =>
      other is AccountEntry &&
      other.username == username &&
      other.password == password;

  @override
  int get hashCode => Object.hash(username, password);
}
