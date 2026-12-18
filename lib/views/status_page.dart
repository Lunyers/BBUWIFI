import 'package:flutter/material.dart';

import '../providers/app_scope.dart';
import '../ui/components/app_dialog.dart';
import '../ui/components/page_scaffold.dart';
import '../ui/icons.dart';
import 'status/hero_card.dart';
import 'status/recent_logs.dart';
import 'status/side_cards.dart';

/// 状态页：唯一的主操作入口。
class StatusPage extends StatefulWidget {
  const StatusPage({
    super.key,
    required this.onOpenSettings,
    required this.onOpenLogs,
  });

  final VoidCallback onOpenSettings;
  final VoidCallback onOpenLogs;

  @override
  State<StatusPage> createState() => _StatusPageState();
}

class _StatusPageState extends State<StatusPage> {
  Future<void> _login() async {
    final app = AppScope.of(context);
    final settings = app.settings.settings;
    if (settings.username.isEmpty || settings.password.isEmpty) {
      _snack('请先在设置中填写账号和密码');
      return;
    }
    final profile = settings.profile;
    if (profile.userAgent.isEmpty) {
      _snack('请选择设备类型（自定义模式需填写 UA）');
      return;
    }
    await app.auth.login(
      settings: settings,
      userAgent: profile.userAgent,
      deviceLabel: profile.label,
      onRebindConfirm: _confirmRebind,
      onSwitchConfirm: _confirmSwitch,
    );
  }

  Future<void> _check() async {
    final app = AppScope.of(context);
    final profile = app.settings.settings.profile;
    if (profile.userAgent.isEmpty) {
      _snack('请选择设备类型（自定义模式需填写 UA）');
      return;
    }
    await app.auth.checkOnline(
      settings: app.settings.settings,
      userAgent: profile.userAgent,
    );
  }

  /// 只下线当前设备，不重新认证。凭据不参与，所以不校验账号密码。
  Future<void> _logout() async {
    final app = AppScope.of(context);
    final settings = app.settings.settings;
    final profile = settings.profile;
    if (profile.userAgent.isEmpty) {
      _snack('请选择设备类型（自定义模式需填写 UA）');
      return;
    }
    await app.auth.logout(
      settings: settings,
      userAgent: profile.userAgent,
      deviceLabel: profile.label,
    );
  }

  Future<bool> _confirmRebind(String info) async {
    if (!mounted) return false;
    return showConfirmDialog(
      context,
      icon: AppIcons.devices,
      title: '确认更换绑定设备',
      message: info,
      confirmLabel: '确认换绑',
    );
  }

  Future<bool> _confirmSwitch() async {
    if (!mounted) return false;
    return showConfirmDialog(
      context,
      icon: AppIcons.swap,
      title: '当前设备已在线',
      message: '要继续切换设备吗？将先注销当前在线设备，'
          '再按所选设备类型重新认证（会校验账号密码）。',
      confirmLabel: '下线并切换',
    );
  }

  Future<void> _selectProfile(String id) async {
    final app = AppScope.of(context);
    final settings = app.settings.settings;
    if (settings.profileId == id) return;
    await app.settings.save(settings.copyWith(profileId: id));
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final wide = MediaQuery.sizeOf(context).width > 840;
    final hero = StatusHero(
      controller: app,
      onLogin: _login,
      onCheck: _check,
      onLogout: _logout,
      onCancel: app.auth.cancel,
      onOpenSettings: widget.onOpenSettings,
    );
    final recent = RecentLogs(
      entries: app.logs.entries,
      onOpenLogs: widget.onOpenLogs,
    );
    final settings = app.settings.settings;
    final device = DeviceCard(settings: settings, onSelect: _selectProfile);
    final network = NetworkCard(
      settings: settings,
      onOpenSettings: widget.onOpenSettings,
    );

    return PageScaffold(
      title: '状态',
      child: wide
          ? SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 24, 28),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            hero,
                            const SizedBox(height: 12),
                            recent,
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 1,
                        child: Column(
                          children: [
                            device,
                            const SizedBox(height: 12),
                            network,
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              children: [
                hero,
                const SizedBox(height: 12),
                recent,
                const SizedBox(height: 12),
                device,
                const SizedBox(height: 12),
                network,
              ],
            ),
    );
  }
}
