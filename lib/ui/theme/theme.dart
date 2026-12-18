import 'dart:io' show Platform;

import 'package:flutter/material.dart';

import '../../enum/app_color_style.dart';
import '../surface.dart';
import 'color.dart';
import 'shape.dart';
import 'typography.dart';

/// 组装浅色 / 深色主题。
///
/// 视觉规则见 `docs/ui.md`：四档表面、超椭圆、`AppTextStyle`，结构色为中性，
/// 只有主色与状态色带彩度。
ThemeData buildTheme({
  required Brightness brightness,
  Color seed = kSeedBlue,
  AppColorStyle colorStyle = AppColorStyle.vivid,
  bool pureBlack = false,
  String? fontFamily,
}) {
  final scheme = buildColorScheme(
    brightness: brightness,
    seed: seed,
    style: colorStyle,
    pureBlack: pureBlack,
  );
  final outline = scheme.outlineVariant;
  // 生产环境：Windows 用微软雅黑 UI（对齐苹方观感），Android 用系统 sans-serif-medium。
  // 测试传入的子集字体不加回退，否则缺字会落到系统字体，golden 在不同机器上就不一致。
  final resolvedFamily =
      fontFamily ?? (Platform.isAndroid ? 'sans-serif-medium' : kUiFontFamily);
  final text = buildTextTheme().apply(
    fontFamily: resolvedFamily,
    fontFamilyFallback: fontFamily != null
        ? null
        : (Platform.isAndroid
            ? const <String>['sans-serif', 'Noto Sans SC']
            : kUiFontFallback),
  );
  final dark = brightness == Brightness.dark;
  // 玻璃控件的默认填充：比卡片再实一点，保证按钮与输入框在玻璃上有边界。
  final glassPill = Colors.white.withValues(alpha: dark ? .075 : .46);
  final glassHairline =
      (dark ? Colors.white : Colors.black).withValues(alpha: dark ? .10 : .06);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    extensions: <ThemeExtension<dynamic>>[
      AppPalette.forBrightness(brightness),
    ],
    scaffoldBackgroundColor: scheme.surfaceOf(SurfaceLevel.page),
    splashFactory: InkRipple.splashFactory,
    textTheme: text,
    dividerColor: scheme.divider,
    cardTheme: CardThemeData(
      color: scheme.surfaceOf(SurfaceLevel.card),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: AppShape.radius(CardCorner.desktop),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: AppShape.radius(AppCorner.alert),
      titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
      contentTextStyle:
          text.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: glassPill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: text.titleSmall?.copyWith(
        color: scheme.onSurfaceVariant.withValues(alpha: .55),
      ),
      labelStyle: text.titleSmall?.copyWith(color: scheme.onSurfaceVariant),
      border: AppShape.input(color: outline),
      enabledBorder: AppShape.input(color: outline),
      disabledBorder: AppShape.input(color: outline.withValues(alpha: .5)),
      focusedBorder: AppShape.input(color: scheme.primary, width: 2),
      errorBorder: AppShape.input(color: scheme.error),
      focusedErrorBorder: AppShape.input(color: scheme.error, width: 2),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: AppShape.pill,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        // 与 `PrimaryAction` 同一套主操作色：深色取 inversePrimary，
        // 否则 material 的 tone 80 浅底会发飘。
        backgroundColor: primaryFillFor(scheme),
        foregroundColor: onColorFor(primaryFillFor(scheme)),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: AppShape.pill,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        backgroundColor: glassPill,
        side: BorderSide(color: glassHairline),
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: AppShape.pill,
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w500),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.onPrimary
            : scheme.onSurfaceVariant,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.surfaceContainerHighest,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Colors.white.withValues(alpha: dark ? .14 : .82),
      contentTextStyle: text.titleSmall?.copyWith(color: scheme.onSurface),
      shape: AppShape.radius(AppCorner.md),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 64,
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      indicatorColor: Colors.white.withValues(alpha: dark ? .14 : .70),
      labelTextStyle: WidgetStatePropertyAll<TextStyle>(
        text.labelMedium!.copyWith(fontWeight: FontWeight.w500),
      ),
    ),
  );
}
