import 'package:flutter/material.dart';

import '../../core/auth_service.dart' show LoginSuccess, OnlineStatus;
import '../../providers/app_controller.dart';
import '../../providers/auth_controller.dart';
import '../../ui/components/app_card.dart';
import '../../ui/components/primary_action.dart';
import '../../ui/components/result_banner.dart';
import '../../ui/components/status_chip.dart';
import '../../ui/icons.dart';
import '../../ui/theme/color.dart';
import '../../ui/theme/shape.dart';
import '../../ui/theme/typography.dart';

/// 状态 Hero 卡：状态、账号、在线时长、主操作与结果横幅。
class StatusHero extends StatelessWidget {
  const StatusHero({
    super.key,
    required this.controller,
    required this.onLogin,
    required this.onCheck,
    required this.onLogout,
    required this.onCancel,
    required this.onOpenSettings,
  });

  final AppController controller;
  final Future<void> Function() onLogin;
  final Future<void> Function() onCheck;
  final Future<void> Function() onLogout;
  final VoidCallback onCancel;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final auth = controller.auth;
    final settings = controller.settings.settings;
    final (label, tone) = _statusOf(auth);
    final outcome = auth.outcome;
    final duration = outcome is LoginSuccess ? outcome.onlineDuration : null;
    final showHint =
        auth.onlineStatus == null || auth.onlineStatus == OnlineStatus.unknown;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          radius: CardCorner.sharp,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  StatusChip(label: label, tone: tone),
                  const Spacer(),
                  Text(
                    'GiWiFi 校园网',
                    style: AppTextStyle.caption1.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                settings.username.isEmpty ? '未填写账号' : settings.username,
                style: AppTextStyle.title1.copyWith(color: scheme.onSurface),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '当前设备 · ${settings.profile.label}',
                style: AppTextStyle.footnote.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 24,
                runSpacing: 12,
                children: [
                  _InfoTile(
                    label: '在线时长',
                    value:
                        duration == null || duration.isEmpty ? '暂无' : duration,
                  ),
                  _InfoTile(label: '认证设备', value: settings.profile.label),
                  _InfoTile(
                    label: '门户',
                    value: settings.serverUrl,
                    mono: true,
                  ),
                ],
              ),
              ResultBanner(
                message: auth.busy ? auth.progressMessage : auth.message,
                tone: _toneOf(auth),
              ),
              const SizedBox(height: 16),
              PrimaryAction(
                label: auth.busy ? '停止认证' : '一键认证',
                icon: auth.busy ? null : AppIcons.power,
                busy: auth.busy,
                onPressed: auth.busy ? onCancel : onLogin,
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: auth.busy || auth.checking ? null : onCheck,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      child: auth.checking
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('检查状态'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: auth.busy ? null : onLogout,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                      ),
                      child: const Text('下线'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showHint) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: AppPalette.of(context).warningContainer.withValues(
                    alpha: scheme.brightness == Brightness.dark ? .38 : .60,
                  ),
              borderRadius:
                  const BorderRadius.all(Radius.circular(AppCorner.md)),
            ),
            child: Row(
              children: [
                Icon(
                  AppIcons.warning,
                  size: 18,
                  color: AppPalette.of(context).warning,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '未确认校园网状态，请连接 GiWiFi 无线网络后检查。',
                    style: AppTextStyle.footnote.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (settings.username.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextButton.icon(
              onPressed: onOpenSettings,
              icon: const Icon(AppIcons.settings, size: 18),
              label: const Text('去设置填写账号'),
            ),
          ),
      ],
    );
  }

  static (String, StatusTone) _statusOf(AuthController auth) {
    if (auth.busy) return ('认证中', StatusTone.progress);
    return switch (auth.onlineStatus) {
      OnlineStatus.online => ('已认证', StatusTone.success),
      OnlineStatus.offline => ('未认证', StatusTone.warning),
      OnlineStatus.unknown => ('状态未知', StatusTone.warning),
      null => ('未检测', StatusTone.neutral),
    };
  }

  static ResultTone _toneOf(AuthController auth) {
    if (auth.busy) return ResultTone.progress;
    if (auth.success) return ResultTone.success;
    if (auth.onlineStatus == OnlineStatus.unknown) return ResultTone.neutral;
    return ResultTone.failure;
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
    this.mono = false,
  });

  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 88, maxWidth: 240),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTextStyle.caption1.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: (mono ? AppTextStyle.monoSmall : AppTextStyle.subheadline)
                .copyWith(color: scheme.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
