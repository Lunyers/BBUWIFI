import 'package:flutter/material.dart';

import '../common/app_info.dart';
import '../common/formatting.dart';
import '../core/platform/open_url.dart';
import '../models/account_entry.dart';
import '../models/settings.dart';
import '../providers/app_controller.dart';
import '../ui/components/page_scaffold.dart';
import 'settings/about_card.dart';
import 'settings/account_card.dart';
import 'settings/appearance_card.dart';
import 'settings/device_card.dart';
import 'settings/network_card.dart';
import 'shell/page_content.dart';

/// 设置页：账号、设备、网络、外观、关于。
///
/// 账号/设备/网络是草稿，点「保存」统一落盘；外观改动立即生效（主题需要
/// 实时预览），但仍写同一份配置。
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _username;
  late final TextEditingController _password;
  late final TextEditingController _server;
  late final TextEditingController _acName;
  late final TextEditingController _customUa;

  late String _profileId;
  late bool _remember;
  bool _obscurePassword = true;
  bool _saving = false;

  AppController get _app => widget.controller;
  Settings get _settings => _app.settings.settings;

  @override
  void initState() {
    super.initState();
    final settings = _settings;
    _username = TextEditingController(text: settings.username);
    _password = TextEditingController(text: settings.password);
    _server = TextEditingController(text: settings.serverUrl);
    _acName = TextEditingController(text: settings.wlanAcName);
    _customUa = TextEditingController(text: settings.customUa);
    _profileId = settings.profileId;
    _remember = settings.remember;
  }

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    _server.dispose();
    _acName.dispose();
    _customUa.dispose();
    super.dispose();
  }

  /// 已保存账号 + 当前输入框里的账号：同名覆盖密码，新账号插到最前。
  List<AccountEntry> _mergedAccounts() {
    final name = _username.text.trim();
    final list = <AccountEntry>[..._settings.accounts];
    if (name.isEmpty) return list;
    final entry = AccountEntry(username: name, password: _password.text);
    final index = list.indexWhere((item) => item.username == name);
    if (index >= 0) {
      list[index] = entry;
    } else {
      list.insert(0, entry);
    }
    return list;
  }

  Settings _draft() {
    return Settings(
      username: _username.text.trim(),
      password: _password.text,
      accounts: _mergedAccounts(),
      serverUrl: normalizeBaseUrl(_server.text),
      wlanAcName: _acName.text.trim(),
      profileId: _profileId,
      customUa: _customUa.text.trim(),
      remember: _remember,
      themeMode: _settings.themeMode,
      seedColor: _settings.seedColor,
      colorStyle: _settings.colorStyle,
      pureBlack: _settings.pureBlack,
    );
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await _app.settings.save(_draft());
    if (!mounted) return;
    setState(() => _saving = false);
    _snack('设置已保存');
  }

  /// 点已保存账号：填入输入框并立即切换为当前账号（只改账号密码，其他草稿不动）。
  Future<void> _switchAccount(AccountEntry entry) async {
    _username.text = entry.username;
    _password.text = entry.password;
    setState(() {});
    await _app.settings.save(
      _settings.copyWith(username: entry.username, password: entry.password),
    );
    if (mounted) _snack('已切换到 ${entry.username}');
  }

  Future<void> _removeAccount(AccountEntry entry) async {
    final remaining = _settings.accounts
        .where((item) => item.username != entry.username)
        .toList();
    final removingActive = _username.text.trim() == entry.username;
    if (removingActive) {
      _username.clear();
      _password.clear();
    }
    setState(() {});
    await _app.settings.save(
      removingActive
          ? _settings.copyWith(
              username: '',
              password: '',
              accounts: remaining,
            )
          : _settings.copyWith(accounts: remaining),
    );
    if (mounted) _snack('已删除 ${entry.username}');
  }

  /// 新账号：清空输入框，保存后自动并入列表。
  void _newAccount() {
    _username.clear();
    _password.clear();
    setState(() {});
  }

  Future<void> _saveAppearance(Settings Function(Settings) update) {
    return _app.settings.save(update(_settings));
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openRepo() async {
    final opened = await openExternalUrl(kRepoUrl);
    if (!opened) _snack('未能打开浏览器，仓库地址：$kRepoUrl');
  }

  @override
  Widget build(BuildContext context) {
    return PageScaffold(
      title: '设置',
      actions: [
        FilledButton(
          onPressed: _saving ? null : _save,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
          child: Text(_saving ? '保存中…' : '保存'),
        ),
      ],
      child: PageContent(
        maxWidth: 720,
        children: [
          AccountCard(
            username: _username,
            password: _password,
            obscurePassword: _obscurePassword,
            onToggleObscure: () => setState(
              () => _obscurePassword = !_obscurePassword,
            ),
            remember: _remember,
            onRememberChanged: (value) => setState(() => _remember = value),
            accounts: _settings.accounts,
            activeUsername: _username.text.trim(),
            onSwitchAccount: _switchAccount,
            onRemoveAccount: _removeAccount,
            onNewAccount: _newAccount,
          ),
          SettingsDeviceCard(
            profileId: _profileId,
            customUa: _customUa,
            onSelect: (id) => setState(() => _profileId = id),
          ),
          SettingsNetworkCard(
            server: _server,
            acName: _acName,
          ),
          AppearanceCard(
            settings: _settings,
            onUpdate: _saveAppearance,
            wallpaperSeed: _app.wallpaperSeed,
            wallpaperSupported: _app.wallpaperSupported,
          ),
          AboutCard(onOpenRepo: _openRepo),
        ],
      ),
    );
  }
}
