import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../models/log_entry.dart';
import '../models/settings.dart';
import 'platform/config_dir.dart';
import 'platform/secret_store.dart';

/// 设置与操作日志的 JSON 仓储。
///
/// 写操作串行执行，并采用「临时文件 + rename」保证原子性；读取只打一次盘，
/// 之后走内存快照。文件损坏或权限不足时回落默认值，不把异常抛给界面。
class SettingsRepository {
  SettingsRepository({this.configDirOverride, this.maxLogEntries = 50});

  static const String keyLog = 'log';

  final String? configDirOverride;
  final int maxLogEntries;

  File? _file;
  Map<String, dynamic>? _cache;
  Future<void> _queue = Future<void>.value();

  Future<File> _configFile() async {
    final cached = _file;
    if (cached != null) return cached;

    final dir = Directory(
      await configDir(override: configDirOverride),
    );
    await dir.create(recursive: true);
    return _file = File(
      '${dir.path}${Platform.pathSeparator}settings.json',
    );
  }

  Future<Map<String, dynamic>> _readAll() async {
    final cached = _cache;
    if (cached != null) return cached;

    try {
      final file = await _configFile();
      if (!await file.exists()) return _cache = <String, dynamic>{};
      final raw = await file.readAsString();
      final data = jsonDecode(raw);
      if (data is Map<String, dynamic>) return _cache = data;
      return _cache = <String, dynamic>{};
    } catch (_) {
      // 不缓存失败结果：下一次读取或写入会重新尝试。
      return <String, dynamic>{};
    }
  }

  /// 把读-改-写整段串行化，避免并发追加互相覆盖。
  Future<T> _serialized<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _queue = _queue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  Future<void> _writeNow(Map<String, dynamic> data) async {
    final file = await _configFile();
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(data), flush: true);
    await tmp.rename(file.path);
    _cache = data;
  }

  /// 读配置；落盘的密码若带 DPAPI 前缀会在这里还原成明文供界面使用。
  Future<Settings> load() async {
    final data = Map<String, dynamic>.of(await _readAll());
    final rawPassword = data[Settings.keyPassword];
    if (rawPassword is String && rawPassword.isNotEmpty) {
      data[Settings.keyPassword] = decryptSecret(rawPassword);
    }
    data[Settings.keyAccounts] = _decryptAccounts(data[Settings.keyAccounts]);
    return Settings.fromJson(data);
  }

  Future<void> save(Settings settings) => _serialized(() async {
        final data = await _readAll();
        // 已移除的保活开关，旧配置残留会在下次保存时清掉。
        data.remove('keep_alive');
        if (settings.remember) {
          data[Settings.keyUsername] = settings.username;
          // 落盘前加密（Windows DPAPI）；其他平台退回明文。
          data[Settings.keyPassword] = encryptSecret(settings.password);
          data[Settings.keyAccounts] = settings.accounts
              .map(
                (account) => <String, Object?>{
                  'username': account.username,
                  'password': encryptSecret(account.password),
                },
              )
              .toList();
        } else {
          data.remove(Settings.keyUsername);
          data.remove(Settings.keyPassword);
          data.remove(Settings.keyAccounts);
        }
        data[Settings.keyServerUrl] = settings.serverUrl;
        data[Settings.keyWlanAcName] = settings.wlanAcName;
        data[Settings.keyProfileId] = settings.profileId;
        data[Settings.keyCustomUa] = settings.customUa;
        data[Settings.keyRemember] = settings.remember;
        data[Settings.keyThemeMode] = settings.themeMode.name;
        data[Settings.keySeedColor] = settings.seedColor;
        data[Settings.keyColorStyle] = settings.colorStyle.name;
        data[Settings.keyPureBlack] = settings.pureBlack;
        await _writeNow(data);
      });

  Future<List<LogEntry>> loadLog() async {
    final raw = (await _readAll())[keyLog];
    return _parseLog(raw);
  }

  Future<void> appendLog(LogEntry entry) => _serialized(() async {
        final data = await _readAll();
        final list = _parseLog(data[keyLog]);
        list.insert(0, entry);
        data[keyLog] = list.take(maxLogEntries).map((e) => e.toJson()).toList();
        await _writeNow(data);
      });

  Future<void> clearLog() => _serialized(() async {
        final data = await _readAll();
        data.remove(keyLog);
        await _writeNow(data);
      });

  /// 账号列表里的密码逐条解密；结构不动，脏条目交给 `Settings.fromJson` 跳过。
  Object? _decryptAccounts(Object? raw) {
    if (raw is! List) return raw;
    return raw.map((item) {
      if (item is! Map) return item;
      final copy = <String, dynamic>{...item};
      final password = copy['password'];
      if (password is String && password.isNotEmpty) {
        copy['password'] = decryptSecret(password);
      }
      return copy;
    }).toList();
  }

  List<LogEntry> _parseLog(Object? raw) {
    if (raw is! List) return <LogEntry>[];
    try {
      return raw
          .map((e) => LogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return <LogEntry>[];
    }
  }
}
