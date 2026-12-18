import 'package:flutter/material.dart';

/// 等宽字体：日志、时间戳、协议值。
const String kMonoFontFamily = 'JetBrainsMono';

/// 界面字号，取自 FlClash 的 `AppTextStyle`（iOS Dynamic Type 默认档）。
abstract final class AppTextStyle {
  static const TextStyle display = TextStyle(
    fontSize: 40,
    height: 1.10,
    fontWeight: FontWeight.w700,
    letterSpacing: -1,
  );

  static const TextStyle largeTitle = TextStyle(
    fontSize: 34,
    height: 1.21,
    fontWeight: FontWeight.w700,
    letterSpacing: -.4,
  );

  static const TextStyle title1 = TextStyle(
    fontSize: 28,
    height: 1.21,
    fontWeight: FontWeight.w700,
    letterSpacing: -.4,
  );

  static const TextStyle pageTitle = TextStyle(
    fontSize: 24,
    height: 1.25,
    fontWeight: FontWeight.w600,
    letterSpacing: -.2,
  );

  static const TextStyle title2 = TextStyle(
    fontSize: 22,
    height: 1.27,
    fontWeight: FontWeight.w700,
    letterSpacing: -.2,
  );

  static const TextStyle title3 = TextStyle(
    fontSize: 20,
    height: 1.25,
    fontWeight: FontWeight.w400,
  );

  static const TextStyle headline = TextStyle(
    fontSize: 17,
    height: 1.29,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(fontSize: 17, height: 1.29);

  static const TextStyle callout = TextStyle(fontSize: 16, height: 1.31);

  static const TextStyle subheadline = TextStyle(fontSize: 15, height: 1.33);

  static const TextStyle footnote = TextStyle(fontSize: 14, height: 1.40);

  static const TextStyle caption1 = TextStyle(fontSize: 13, height: 1.33);

  static const TextStyle caption2 = TextStyle(fontSize: 12, height: 1.20);

  /// 等宽正文（日志消息）。
  static const TextStyle mono = TextStyle(
    fontFamily: kMonoFontFamily,
    fontSize: 14,
    height: 1.38,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );

  /// 等宽小字（时间戳、计数）。
  static const TextStyle monoSmall = TextStyle(
    fontFamily: kMonoFontFamily,
    fontSize: 12,
    height: 1.27,
    fontFeatures: <FontFeature>[FontFeature.tabularFigures()],
  );
}

/// 把 [AppTextStyle] 映射到 Material 的 `TextTheme`。
TextTheme buildTextTheme() {
  return const TextTheme(
    displayLarge: AppTextStyle.display,
    displayMedium: AppTextStyle.largeTitle,
    displaySmall: AppTextStyle.title1,
    headlineLarge: AppTextStyle.pageTitle,
    headlineMedium: AppTextStyle.title2,
    headlineSmall: AppTextStyle.title3,
    titleLarge: AppTextStyle.headline,
    titleMedium: AppTextStyle.callout,
    titleSmall: AppTextStyle.subheadline,
    bodyLarge: AppTextStyle.body,
    bodyMedium: AppTextStyle.subheadline,
    bodySmall: AppTextStyle.footnote,
    labelLarge: AppTextStyle.subheadline,
    labelMedium: AppTextStyle.caption1,
    labelSmall: AppTextStyle.caption2,
  );
}
