import 'package:flutter/material.dart';

import '../../ui/components/app_card.dart';
import '../../ui/components/app_text_field.dart';
import 'settings_widgets.dart';

/// 设置页的网络分组：服务器、AC 名称。
class SettingsNetworkCard extends StatelessWidget {
  const SettingsNetworkCard({
    super.key,
    required this.server,
    required this.acName,
  });

  final TextEditingController server;
  final TextEditingController acName;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: SectionHeader(title: '网络'),
          ),
          SettingsLabeledField(
            label: '服务器地址',
            child: AppTextField(
              controller: server,
              bare: true,
              monospace: true,
              hint: 'http://1.1.3.3',
            ),
          ),
          const SettingsDivider(),
          SettingsLabeledField(
            label: 'AC 名称',
            child: AppTextField(
              controller: acName,
              bare: true,
              monospace: true,
              hint: 'BBXYM8',
            ),
          ),
        ],
      ),
    );
  }
}
