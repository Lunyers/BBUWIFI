import 'package:flutter/material.dart';

import '../../models/device_profile.dart';
import '../../models/settings.dart';
import '../../ui/components/app_card.dart';
import '../../ui/components/setting_row.dart';
import '../../ui/icons.dart';
import '../../ui/theme/shape.dart';
import '../../ui/theme/typography.dart';

/// 右栏的设备选择：五个预设，选中项只用主色勾选。
class DeviceCard extends StatelessWidget {
  const DeviceCard({super.key, required this.settings, required this.onSelect});

  final Settings settings;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: CardCorner.sharp,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: SectionHeader(
              title: '当前设备',
              subtitle: '认证成功后占用对应终端槽位',
            ),
          ),
          for (final profile in DeviceProfile.presets)
            InkWell(
              onTap: () => onSelect(profile.id),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Icon(
                      profile.id == settings.profileId
                          ? AppIcons.checkCircle
                          : AppIcons.unselected,
                      size: 18,
                      color: profile.id == settings.profileId
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        profile.label,
                        style: AppTextStyle.callout.copyWith(
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NetworkCard extends StatelessWidget {
  const NetworkCard(
      {super.key, required this.settings, required this.onOpenSettings});

  final Settings settings;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: CardCorner.sharp,
      padding: const EdgeInsets.all(16),
      onTap: onOpenSettings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SectionHeader(
            title: '网络',
            trailing: Icon(AppIcons.chevron, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          InfoRow(label: '服务器', value: settings.serverUrl),
          InfoRow(label: 'AC 名称', value: settings.wlanAcName),
          InfoRow(
            label: 'UA',
            value: settings.profile.userAgent.isEmpty
                ? '未填写'
                : settings.profile.userAgent,
          ),
          const SizedBox(height: 6),
          Text(
            '点击在设置中修改',
            style: AppTextStyle.footnote.copyWith(color: scheme.primary),
          ),
        ],
      ),
    );
  }
}
