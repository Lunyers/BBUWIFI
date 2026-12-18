import 'package:bbuwifi/enum/app_color_style.dart';
import 'package:bbuwifi/ui/surface.dart';
import 'package:bbuwifi/ui/theme/color.dart';
import 'package:bbuwifi/ui/theme/shape.dart';
import 'package:bbuwifi/ui/theme/theme.dart';
import 'package:bbuwifi/ui/theme/typography.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('颜色', () {
    test('pureBlack 只影响深色', () {
      final dark = buildColorScheme(
        brightness: Brightness.dark,
        pureBlack: true,
      );
      final light = buildColorScheme(
        brightness: Brightness.light,
        pureBlack: true,
      );

      expect(dark.surface, Colors.black);
      expect(light.surface, isNot(Colors.black));
    });

    test('种子色决定主色', () {
      final blue = buildColorScheme(brightness: Brightness.light);
      final gold = buildColorScheme(
        brightness: Brightness.light,
        seed: kSeedGold,
      );

      expect(blue.primary, isNot(gold.primary));
    });

    test('monochrome 风格不保留彩度', () {
      final scheme = buildColorScheme(
        brightness: Brightness.light,
        style: AppColorStyle.monochrome,
      );
      final hsl = HSLColor.fromColor(scheme.primary);

      expect(hsl.saturation, lessThan(.05));
    });

    test('tinted 表面带一层种子色相', () {
      final vivid = buildColorScheme(brightness: Brightness.light);
      final tinted = buildColorScheme(
        brightness: Brightness.light,
        style: AppColorStyle.tinted,
      );

      expect(tinted.surfaceContainer, isNot(vivid.surfaceContainer));
    });
  });

  group('表面层级', () {
    test('深色四档表面互不相同', () {
      final scheme = buildColorScheme(brightness: Brightness.dark);
      final levels = SurfaceLevel.values.map(scheme.surfaceOf).toSet();

      expect(levels, hasLength(SurfaceLevel.values.length));
    });

    test('浅色页面用 surfaceContainer，卡片更亮', () {
      final scheme = buildColorScheme(brightness: Brightness.light);

      expect(scheme.surfaceOf(SurfaceLevel.page), scheme.surfaceContainer);
      expect(scheme.surfaceOf(SurfaceLevel.card), scheme.surfaceBright);
    });

    test('侧栏在深色用 surfaceContainerLow', () {
      final scheme = buildColorScheme(brightness: Brightness.dark);

      expect(scheme.chromeSurface, scheme.surfaceContainerLow);
    });
  });

  group('字体与形状', () {
    test('页面标题 24，脚注 14，等宽字体固定', () {
      expect(AppTextStyle.pageTitle.fontSize, 24);
      expect(AppTextStyle.footnote.fontSize, 14);
      expect(AppTextStyle.caption1.fontSize, 13);
      expect(AppTextStyle.callout.fontSize, 16);
      expect(AppTextStyle.mono.fontFamily, kMonoFontFamily);
    });

    test('卡片与按钮使用超椭圆', () {
      final theme = buildTheme(brightness: Brightness.light);

      expect(theme.cardTheme.shape, isA<RoundedSuperellipseBorder>());
      expect(
        theme.filledButtonTheme.style?.shape?.resolve({}),
        isA<RoundedSuperellipseBorder>(),
      );
      expect(AppShape.pill, isA<RoundedSuperellipseBorder>());
      expect(AppShape.input(), isA<ShapedInputBorder>());
    });

    test('主题带状态色扩展，且随亮度切换', () {
      final light = buildTheme(brightness: Brightness.light);
      final dark = buildTheme(brightness: Brightness.dark);

      final lightPalette = light.extension<AppPalette>()!;
      final darkPalette = dark.extension<AppPalette>()!;
      expect(lightPalette.success, isNot(darkPalette.success));
    });
  });
}
