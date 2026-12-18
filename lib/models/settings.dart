import '../enum/app_color_style.dart';
import '../enum/app_theme_mode.dart';
import 'account_entry.dart';
import 'device_profile.dart';

/// 本机保存的登录、网络与外观设置。
///
/// 字段与 `settings.json` 的键一一对应；读取时任何缺失或类型不符都回落默认值，
/// 不允许把存储异常抛到界面。
class Settings {
  const Settings({
    this.username = '',
    this.password = '',
    this.accounts = const <AccountEntry>[],
    this.serverUrl = 'http://100.100.9.2',
    this.wlanAcName = 'GiWiFi_lnsfHG',
    this.profileId = 'pc',
    this.customUa = '',
    this.remember = true,
    this.themeMode = AppThemeMode.system,
    this.seedColor = defaultSeedColor,
    this.wallpaperColor = true,
    this.colorStyle = AppColorStyle.vivid,
    this.pureBlack = false,
  });

  /// 默认主色：FlClash 蓝。与 `ui/theme/color.dart` 的 `kSeedBlue` 同值；
  /// `models/` 不引用 `ui/`，因此这里用字面量。
  static const int defaultSeedColor = 0xFF007AFF;

  /// 最多保留的账号数：再多就该自己去删，避免配置文件被账号列表撑大。
  static const int maxAccounts = 20;

  static const String keyUsername = 'username';
  static const String keyPassword = 'password';
  static const String keyAccounts = 'accounts';
  static const String keyServerUrl = 'server_url';
  static const String keyWlanAcName = 'wlan_ac_name';
  static const String keyProfileId = 'profile_id';
  static const String keyCustomUa = 'custom_ua';
  static const String keyRemember = 'remember';
  static const String keyThemeMode = 'theme_mode';
  static const String keySeedColor = 'seed_color';
  static const String keyWallpaperColor = 'wallpaper_color';
  static const String keyColorStyle = 'color_style';
  static const String keyPureBlack = 'pure_black';

  final String username;
  final String password;

  /// 已保存的账号列表，含当前账号（保存时会自动并入）。
  final List<AccountEntry> accounts;
  final String serverUrl;
  final String wlanAcName;
  final String profileId;
  final String customUa;
  final bool remember;
  final AppThemeMode themeMode;
  final int seedColor;

  /// 是否从桌面壁纸取主题色（Monet 取色）；取不到时回落 [seedColor]。
  final bool wallpaperColor;
  final AppColorStyle colorStyle;
  final bool pureBlack;

  /// 当前选择对应的认证设备；自定义模式取填写的 UA。
  DeviceProfile get profile {
    if (profileId == 'custom') {
      return DeviceProfile(
        id: 'custom',
        label: '自定义',
        userAgent: customUa.trim(),
      );
    }
    return DeviceProfile.byId(profileId);
  }

  Settings copyWith({
    String? username,
    String? password,
    List<AccountEntry>? accounts,
    String? serverUrl,
    String? wlanAcName,
    String? profileId,
    String? customUa,
    bool? remember,
    AppThemeMode? themeMode,
    int? seedColor,
    bool? wallpaperColor,
    AppColorStyle? colorStyle,
    bool? pureBlack,
  }) {
    return Settings(
      username: username ?? this.username,
      password: password ?? this.password,
      accounts: accounts ?? this.accounts,
      serverUrl: serverUrl ?? this.serverUrl,
      wlanAcName: wlanAcName ?? this.wlanAcName,
      profileId: profileId ?? this.profileId,
      customUa: customUa ?? this.customUa,
      remember: remember ?? this.remember,
      themeMode: themeMode ?? this.themeMode,
      seedColor: seedColor ?? this.seedColor,
      wallpaperColor: wallpaperColor ?? this.wallpaperColor,
      colorStyle: colorStyle ?? this.colorStyle,
      pureBlack: pureBlack ?? this.pureBlack,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
        keyUsername: username,
        keyPassword: password,
        keyAccounts: accounts.map((a) => a.toJson()).toList(),
        keyServerUrl: serverUrl,
        keyWlanAcName: wlanAcName,
        keyProfileId: profileId,
        keyCustomUa: customUa,
        keyRemember: remember,
        keyThemeMode: themeMode.name,
        keySeedColor: seedColor,
        keyWallpaperColor: wallpaperColor,
        keyColorStyle: colorStyle.name,
        keyPureBlack: pureBlack,
      };

  factory Settings.fromJson(Map<String, Object?> json) {
    String readString(String key, String fallback) {
      final value = json[key];
      return value is String ? value : fallback;
    }

    bool readBool(String key, bool fallback) {
      final value = json[key];
      return value is bool ? value : fallback;
    }

    T readEnum<T extends Enum>(List<T> values, String key, T fallback) {
      final value = json[key];
      if (value is String) {
        for (final candidate in values) {
          if (candidate.name == value) return candidate;
        }
      }
      return fallback;
    }

    final rawSeed = json[keySeedColor];
    final seed = rawSeed is int && rawSeed > 0 && rawSeed <= 0xFFFFFFFF
        ? rawSeed
        : defaultSeedColor;

    final username = readString(keyUsername, '');
    final password = readString(keyPassword, '');
    final accounts = _readAccounts(json[keyAccounts]);
    // 旧配置没有账号列表：把当前账号补进去，界面才有的可选。
    if (username.isNotEmpty &&
        !accounts.any((entry) => entry.username == username)) {
      accounts.insert(0, AccountEntry(username: username, password: password));
    }

    return Settings(
      username: username,
      password: password,
      accounts: List<AccountEntry>.unmodifiable(accounts),
      serverUrl: readString(keyServerUrl, 'http://100.100.9.2'),
      wlanAcName: readString(keyWlanAcName, 'GiWiFi_lnsfHG'),
      profileId: readString(keyProfileId, 'pc'),
      customUa: readString(keyCustomUa, ''),
      remember: readBool(keyRemember, true),
      themeMode: readEnum(
        AppThemeMode.values,
        keyThemeMode,
        AppThemeMode.system,
      ),
      seedColor: seed,
      wallpaperColor: readBool(keyWallpaperColor, true),
      colorStyle: readEnum(
        AppColorStyle.values,
        keyColorStyle,
        AppColorStyle.vivid,
      ),
      pureBlack: readBool(keyPureBlack, false),
    );
  }

  /// 账号列表解析：跳过脏条目、按账号去重、超出上限截断。
  static List<AccountEntry> _readAccounts(Object? raw) {
    if (raw is! List) return <AccountEntry>[];
    final result = <AccountEntry>[];
    for (final item in raw) {
      final entry = AccountEntry.tryParse(item);
      if (entry == null) continue;
      if (result.any((existing) => existing.username == entry.username)) {
        continue;
      }
      result.add(entry);
      if (result.length >= maxAccounts) break;
    }
    return result;
  }
}
