import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../common/app_info.dart';
import '../../enum/app_theme_mode.dart';
import '../../providers/app_scope.dart';
import '../../ui/components/app_dialog.dart';
import '../../ui/glass.dart';
import '../../ui/icons.dart';
import '../../ui/surface.dart';
import '../../ui/theme/shape.dart';
import '../../ui/theme/typography.dart';
import 'destinations.dart';

/// 桌面 / 紧凑桌面侧栏：48 宽只留图标，220 宽带文字。
class AppSidebar extends StatelessWidget {
  const AppSidebar({
    super.key,
    required this.compact,
    required this.selected,
    required this.onSelected,
  });

  final bool compact;
  final ShellPage selected;
  final ValueChanged<ShellPage> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final width = compact ? 48.0 : 220.0;

    final spec = GlassSpec.of(context, SurfaceLevel.card);

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: spec.blur, sigmaY: spec.blur),
        child: Container(
          width: width,
          decoration: BoxDecoration(
            color: spec.fillColor,
            border: Border(
              right: BorderSide(color: scheme.divider),
            ),
          ),
          child: SafeArea(
            right: false,
            child: Column(
              children: [
                SizedBox(
                  height: 56,
                  child: compact
                      ? Center(
                          child: Icon(
                            AppIcons.status,
                            color: scheme.primary,
                            size: 20,
                          ),
                        )
                      : Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              Icon(
                                AppIcons.status,
                                color: scheme.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                'BBUWIFI',
                                style: AppTextStyle.headline.copyWith(
                                  color: scheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                const SizedBox(height: 8),
                for (final destination in shellDestinations)
                  _SidebarItem(
                    destination: destination,
                    compact: compact,
                    selected: destination.page == selected,
                    onTap: () => onSelected(destination.page),
                  ),
                const Spacer(),
                _SidebarIconButton(
                  icon: AppIcons.theme,
                  tooltip: '切换主题',
                  onPressed: () => _cycleTheme(context),
                ),
                _SidebarIconButton(
                  icon: AppIcons.about,
                  tooltip: '关于',
                  onPressed: () => _showAbout(context),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _cycleTheme(BuildContext context) {
    final app = AppScope.of(context);
    final current = app.settings.settings.themeMode;
    final next = switch (current) {
      AppThemeMode.system => AppThemeMode.light,
      AppThemeMode.light => AppThemeMode.dark,
      AppThemeMode.dark => AppThemeMode.system,
    };
    app.settings.save(app.settings.settings.copyWith(themeMode: next));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(switch (next) {
            AppThemeMode.system => '主题：跟随系统',
            AppThemeMode.light => '主题：浅色',
            AppThemeMode.dark => '主题：深色',
          }),
        ),
      );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.destination,
    required this.compact,
    required this.selected,
    required this.onTap,
  });

  final ShellDestination destination;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final radius = const BorderRadius.all(Radius.circular(AppCorner.md));

    final item = Material(
      color: selected
          ? GlassSpec.of(context, SurfaceLevel.inset).fillColor
          : Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment:
                compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Container(
                width: 3,
                height: 20,
                decoration: selected
                    ? BoxDecoration(
                        color: scheme.primary,
                        borderRadius: const BorderRadius.only(
                          topRight: Radius.circular(AppCorner.xs),
                          bottomRight: Radius.circular(AppCorner.xs),
                        ),
                      )
                    : null,
              ),
              if (!compact) const SizedBox(width: 13),
              Icon(
                selected ? destination.selectedIcon : destination.icon,
                size: 20,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              if (!compact) ...[
                const SizedBox(width: 10),
                Text(
                  destination.label,
                  style: AppTextStyle.subheadline.copyWith(
                    color:
                        selected ? scheme.onSurface : scheme.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 10, vertical: 2),
      child: compact ? Tooltip(message: destination.label, child: item) : item,
    );
  }
}

class _SidebarIconButton extends StatelessWidget {
  const _SidebarIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: IconButton(
        onPressed: onPressed,
        tooltip: tooltip,
        icon: Icon(icon, size: 20, color: scheme.onSurfaceVariant),
      ),
    );
  }
}

Future<void> _showAbout(BuildContext context) {
  return showInfoDialog(
    context,
    icon: AppIcons.about,
    title: kAppName,
    message: '版本 $kAppVersion\n\n'
        'GiWiFi 校园网认证工具，支持设备类型切换、换绑确认与查看认证记录。\n\n'
        '仓库：$kRepoUrl',
  );
}
