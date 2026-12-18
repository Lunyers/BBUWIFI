import 'package:flutter/material.dart';

/// 通用圆角档位。
abstract final class AppCorner {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 28;
  static const double listGroup = 26;
  static const double alert = 34;
  static const double full = 1000;
}

/// 卡片与卡片内 block 的圆角：比面板更高，按桌面/移动分档。
abstract final class CardCorner {
  static const double desktop = 32;
  static const double mobile = 34;
  static const double block = 20;
  static const double mobileBlock = 22;
  static const double badge = 14;

  /// 直角板块：主页的卡片用直角，内部按钮/胶囊仍是圆角。
  static const double sharp = 0;
}

/// 形状工厂：除输入框外全部用超椭圆。
abstract final class AppShape {
  static const OutlinedBorder xs = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppCorner.xs)));
  static const OutlinedBorder sm = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppCorner.sm)));
  static const OutlinedBorder md = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppCorner.md)));
  static const OutlinedBorder lg = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppCorner.lg)));
  static const OutlinedBorder xl = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppCorner.xl)));
  static const OutlinedBorder pill = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppCorner.full)));

  static OutlinedBorder radius(double radius) =>
      RoundedSuperellipseBorder(borderRadius: BorderRadius.circular(radius));

  /// 输入框：超椭圆 + 可配色描边。
  static InputBorder input({
    Color color = Colors.transparent,
    double width = 1,
    double radius = AppCorner.md,
  }) {
    return ShapedInputBorder(
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: color, width: width),
      ),
    );
  }
}
