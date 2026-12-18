import 'package:flutter/material.dart';

import '../../models/account_entry.dart';
import '../../ui/components/app_card.dart';
import '../../ui/components/app_text_field.dart';
import '../../ui/components/setting_row.dart';
import '../../ui/glass.dart';
import '../../ui/icons.dart';
import '../../ui/surface.dart';
import '../../ui/theme/typography.dart';
import 'settings_widgets.dart';

/// 设置页的账号分组：已保存账号的快捷切换、账号、密码、是否记住。
class AccountCard extends StatelessWidget {
  const AccountCard({
    super.key,
    required this.username,
    required this.password,
    required this.obscurePassword,
    required this.onToggleObscure,
    required this.remember,
    required this.onRememberChanged,
    required this.accounts,
    required this.activeUsername,
    required this.onSwitchAccount,
    required this.onRemoveAccount,
    required this.onNewAccount,
  });

  final TextEditingController username;
  final TextEditingController password;
  final bool obscurePassword;
  final VoidCallback onToggleObscure;
  final bool remember;
  final ValueChanged<bool> onRememberChanged;

  /// 已保存的账号，含当前账号。
  final List<AccountEntry> accounts;
  final String activeUsername;
  final ValueChanged<AccountEntry> onSwitchAccount;
  final ValueChanged<AccountEntry> onRemoveAccount;
  final VoidCallback onNewAccount;

  @override
  Widget build(BuildContext context) {
    final hasSaved = accounts.isNotEmpty;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: SectionHeader(
              title: '账号',
              subtitle: '用于 GiWiFi 门户认证，仅保存在本机',
            ),
          ),
          if (hasSaved) ...[
            SettingsLabeledWrap(
              label: '已保存账号 · 点一下即可切换',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final account in accounts)
                    _AccountChip(
                      label: account.username,
                      active: account.username == activeUsername,
                      onTap: () => onSwitchAccount(account),
                      // 只剩一个时不显示删除：删光了就没得切。
                      onRemove: accounts.length > 1
                          ? () => onRemoveAccount(account)
                          : null,
                    ),
                  _NewAccountChip(onTap: onNewAccount),
                ],
              ),
            ),
            const SettingsDivider(),
          ],
          SettingsLabeledField(
            label: '上网账号',
            child: AppTextField(
              controller: username,
              bare: true,
              hint: '学号 / 手机号',
              textInputAction: TextInputAction.next,
            ),
          ),
          const SettingsDivider(),
          SettingsLabeledField(
            label: '密码',
            child: AppTextField(
              controller: password,
              bare: true,
              obscure: obscurePassword,
              hint: '门户密码',
              textInputAction: TextInputAction.done,
              suffix: IconButton(
                onPressed: onToggleObscure,
                tooltip: obscurePassword ? '显示密码' : '隐藏密码',
                icon: Icon(
                  obscurePassword ? AppIcons.eye : AppIcons.eyeOff,
                  size: 18,
                ),
              ),
            ),
          ),
          SettingRow(
            title: '记住账号密码',
            subtitle: '关闭后不写入本机配置文件',
            trailing: AppSwitch(
              value: remember,
              onChanged: onRememberChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// 已保存账号的玻璃胶囊：当前账号高亮，其余点击即切换。
class _AccountChip extends StatelessWidget {
  const _AccountChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.onRemove,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spec = GlassSpec.of(
      context,
      active ? SurfaceLevel.inset : SurfaceLevel.card,
    );
    final shape = StadiumBorder(
      side: BorderSide(
        color: active ? scheme.primary.withValues(alpha: .45) : spec.border,
      ),
    );

    return Material(
      color: active ? spec.fillColor : Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(12, 7, onRemove == null ? 12 : 6, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: AppTextStyle.subheadline.copyWith(
                  color: active ? scheme.onSurface : scheme.onSurfaceVariant,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 2),
                GestureDetector(
                  onTap: onRemove,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      AppIcons.close,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 新建账号：清空输入框，填完点保存即加入列表。
class _NewAccountChip extends StatelessWidget {
  const _NewAccountChip({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spec = GlassSpec.of(context, SurfaceLevel.card);
    return Material(
      color: Colors.transparent,
      shape: StadiumBorder(side: BorderSide(color: spec.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(AppIcons.add, size: 16, color: scheme.primary),
              const SizedBox(width: 4),
              Text(
                '新账号',
                style: AppTextStyle.subheadline.copyWith(
                  color: scheme.primary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
