import 'package:flutter/material.dart';

import '../../enum/app_color_style.dart';
import '../../enum/app_theme_mode.dart';
import '../../models/settings.dart';
import '../../ui/components/app_card.dart';
import '../../ui/components/setting_row.dart';
import '../../ui/theme/color.dart';
import 'settings_widgets.dart';

/// 设置页的外观分组：主题模式、主色、纯黑、色彩风格。
///
/// 每次改动直接回调保存，不经过页面顶部的「保存」按钮。
class AppearanceCard extends StatelessWidget {
  const AppearanceCard({
    super.key,
    required this.settings,
    required this.onUpdate,
    this.wallpaperSeed,
    this.wallpaperSupported = true,
  });

  final Settings settings;
  final Future<void> Function(Settings Function(Settings)) onUpdate;

  /// 已经从桌面壁纸取到的主题色（没有就只显示开关状态）。
  final int? wallpaperSeed;

  /// 平台是否支持壁纸取色（Android/Linux/macOS 不支持，直接不显示这一项）。
  final bool wallpaperSupported;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 4),
            child: SectionHeader(
              title: '外观',
              subtitle: '改动立即生效',
            ),
          ),
          SettingsLabeledWrap(
            label: '主题模式',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mode in AppThemeMode.values)
                  ChoiceChip(
                    label: Text(_themeLabel(mode)),
                    selected: settings.themeMode == mode,
                    onSelected: (_) => onUpdate(
                      (current) => current.copyWith(themeMode: mode),
                    ),
                  ),
              ],
            ),
          ),
          if (wallpaperSupported) ...[
            const SettingsDivider(),
            SettingRow(
              title: '壁纸取色',
              subtitle: '从桌面壁纸提取主题色（像安卓 Monet / iOS 壁纸着色）',
              trailing: AppSwitch(
                value: settings.wallpaperColor,
                onChanged: (value) => onUpdate(
                  (current) => current.copyWith(wallpaperColor: value),
                ),
              ),
            ),
          ],
          const SettingsDivider(),
          Opacity(
            opacity: wallpaperSupported && settings.wallpaperColor ? .45 : 1,
            child: SettingsLabeledWrap(
              label: wallpaperSupported && settings.wallpaperColor
                  ? '主色 · 壁纸取色时不用'
                  : '主色',
              child: Row(
                children: [
                  if (wallpaperSeed != null) ...[
                    _SeedDot(
                      color: Color(wallpaperSeed!),
                      selected: settings.wallpaperColor,
                      onTap: () => onUpdate(
                        (current) => current.copyWith(wallpaperColor: true),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  _SeedDot(
                    color: kSeedBlue,
                    selected: settings.seedColor == kSeedBlue.toARGB32(),
                    onTap: () => onUpdate(
                      (current) => current.copyWith(
                        seedColor: kSeedBlue.toARGB32(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  _SeedDot(
                    color: kSeedGold,
                    selected: settings.seedColor == kSeedGold.toARGB32(),
                    onTap: () => onUpdate(
                      (current) => current.copyWith(
                        seedColor: kSeedGold.toARGB32(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SettingsDivider(),
          SettingRow(
            title: '纯黑背景',
            subtitle: '仅深色模式生效',
            trailing: AppSwitch(
              value: settings.pureBlack,
              onChanged: (value) => onUpdate(
                (current) => current.copyWith(pureBlack: value),
              ),
            ),
          ),
          const SettingsDivider(),
          SettingsLabeledWrap(
            label: '色彩风格',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final style in AppColorStyle.values)
                  ChoiceChip(
                    label: Text(_styleLabel(style)),
                    selected: settings.colorStyle == style,
                    onSelected: (_) => onUpdate(
                      (current) => current.copyWith(colorStyle: style),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SeedDot extends StatelessWidget {
  const _SeedDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: selected ? '当前主色' : '切换主色',
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          child: selected
              ? Icon(Icons.check, size: 18, color: onColorFor(color))
              : null,
        ),
      ),
    );
  }
}

String _themeLabel(AppThemeMode mode) {
  return switch (mode) {
    AppThemeMode.system => '跟随系统',
    AppThemeMode.light => '浅色',
    AppThemeMode.dark => '深色',
  };
}

String _styleLabel(AppColorStyle style) {
  return switch (style) {
    AppColorStyle.vivid => '鲜艳',
    AppColorStyle.tinted => '着色',
    AppColorStyle.soft => '柔和',
    AppColorStyle.monochrome => '单色',
  };
}
