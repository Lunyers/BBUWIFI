import 'package:flutter/material.dart';

import '../../enum/app_color_style.dart';

/// 默认主色：FlClash 的 iOS 蓝。
const Color kSeedBlue = Color(0xFF007AFF);

/// 可选预设：原品牌金。
const Color kSeedGold = Color(0xFFF3D223);

/// 主操作填充色：深色主题的 `primary` 是 tone 80 的浅色，直接当按钮底色会发飘、
/// 白字压不住；把亮度压到 0.42 取回同色相的饱和色，浅色主题原样返回。
Color primaryFillFor(ColorScheme scheme) {
  final primary = scheme.primary;
  if (scheme.brightness != Brightness.dark) return primary;
  final hsl = HSLColor.fromColor(primary);
  return hsl.lightness > .42 ? hsl.withLightness(.42).toColor() : primary;
}

/// 在给定填充色上取可读的前景（勾选标记等）。
Color onColorFor(Color color) =>
    color.computeLuminance() > .5 ? Colors.black : Colors.white;

/// 危险操作色（iOS 红），与 `ColorScheme.error` 区分：error 表示失败状态，
/// destructive 只用于「清空」「退出」这类不可撤销动作。
const Color kDestructive = Color(0xFFFF3B30);

/// 固定状态色与容器色，不随 seed 漂移。
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.success,
    required this.successContainer,
    required this.warning,
    required this.warningContainer,
    required this.destructive,
  });

  factory AppPalette.forBrightness(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const AppPalette(
        success: Color(0xFF81C784),
        successContainer: Color(0xFF1B5E20),
        warning: Color(0xFFFFB74D),
        warningContainer: Color(0xFF5D3A00),
        destructive: kDestructive,
      );
    }
    return const AppPalette(
      success: Color(0xFF2E7D32),
      successContainer: Color(0xFFC8E6C9),
      warning: Color(0xFFEF6C00),
      warningContainer: Color(0xFFFFE0B2),
      destructive: kDestructive,
    );
  }

  final Color success;
  final Color successContainer;
  final Color warning;
  final Color warningContainer;
  final Color destructive;

  static AppPalette of(BuildContext context) {
    return Theme.of(context).extension<AppPalette>() ??
        AppPalette.forBrightness(Theme.of(context).brightness);
  }

  @override
  AppPalette copyWith({
    Color? success,
    Color? successContainer,
    Color? warning,
    Color? warningContainer,
    Color? destructive,
  }) {
    return AppPalette(
      success: success ?? this.success,
      successContainer: successContainer ?? this.successContainer,
      warning: warning ?? this.warning,
      warningContainer: warningContainer ?? this.warningContainer,
      destructive: destructive ?? this.destructive,
    );
  }

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null) return this;
    return AppPalette(
      success: Color.lerp(success, other.success, t)!,
      successContainer:
          Color.lerp(successContainer, other.successContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      destructive: Color.lerp(destructive, other.destructive, t)!,
    );
  }
}

/// 由 seed 生成完整的 `ColorScheme`。
///
/// `vivid` 与 `tinted` 都用 `DynamicSchemeVariant.content`（主色忠于 seed），
/// `tinted` 额外给表面叠一层 6% seed；`soft` 用 `tonalSpot`；`monochrome` 全灰。
/// `pureBlack` 只影响深色，把页面与最低表面压到纯黑。
ColorScheme buildColorScheme({
  required Brightness brightness,
  Color seed = kSeedBlue,
  AppColorStyle style = AppColorStyle.vivid,
  bool pureBlack = false,
}) {
  var scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    dynamicSchemeVariant: switch (style) {
      AppColorStyle.vivid ||
      AppColorStyle.tinted =>
        DynamicSchemeVariant.content,
      AppColorStyle.soft => DynamicSchemeVariant.tonalSpot,
      AppColorStyle.monochrome => DynamicSchemeVariant.monochrome,
    },
  );

  if (style == AppColorStyle.tinted) {
    Color tint(Color color) =>
        Color.alphaBlend(seed.withValues(alpha: .06), color);
    scheme = scheme.copyWith(
      surface: tint(scheme.surface),
      surfaceDim: tint(scheme.surfaceDim),
      surfaceBright: tint(scheme.surfaceBright),
      surfaceContainerLowest: tint(scheme.surfaceContainerLowest),
      surfaceContainerLow: tint(scheme.surfaceContainerLow),
      surfaceContainer: tint(scheme.surfaceContainer),
      surfaceContainerHigh: tint(scheme.surfaceContainerHigh),
      surfaceContainerHighest: tint(scheme.surfaceContainerHighest),
    );
  }

  if (brightness == Brightness.dark && pureBlack) {
    scheme = scheme.copyWith(
      surface: Colors.black,
      surfaceDim: Colors.black,
      surfaceContainerLowest: Colors.black,
    );
  }

  return scheme;
}
