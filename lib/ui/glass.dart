import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'surface.dart';
import 'theme/shape.dart';

/// 液态玻璃材质：模糊背景 + 半透明填充 + 1px 镜面高光 + 顶部反光。
///
/// 参数随亮度与表面层级变化：浅色用白色半透明叠加，深色用极低不透明度的
/// 白色叠加；层级越深（block / inset）填充越实。所有数值集中在 [GlassSpec]，
/// 视图与业务代码只引用它，不自己写颜色。
@immutable
class GlassSpec {
  const GlassSpec({
    required this.blur,
    required this.fill,
    required this.tint,
    required this.highlight,
    required this.border,
    required this.sheen,
    required this.shadow,
    required this.refraction,
  });

  /// 背景模糊半径。
  final double blur;

  /// 玻璃本体填充。
  final Color fill;

  /// 主色染色：让玻璃带一点环境色，低到不影响中性色结构。
  final Color tint;

  /// 顶部/左侧镜面描边。
  final Color highlight;

  /// 右侧/底部收边。
  final Color border;

  /// 顶部反光层强度。
  final double sheen;

  /// 投影，负责让玻璃浮在背景上。
  final List<BoxShadow> shadow;

  /// 底部折射暗边：玻璃下沿压一点暗，怕的不是亮，是一块平涂的死白。
  final double refraction;

  /// 实际使用的填充色。
  Color get fillColor => Color.alphaBlend(tint, fill);

  static GlassSpec of(BuildContext context, SurfaceLevel level) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final depth = switch (level) {
      SurfaceLevel.page => 0.0,
      SurfaceLevel.card => 1.0,
      SurfaceLevel.block => 2.0,
      SurfaceLevel.inset => 3.0,
    };
    final alpha = (dark ? .035 : .62) + depth * (dark ? .020 : .05);
    final fill = dark
        ? Color.alphaBlend(
            Colors.white.withValues(alpha: alpha),
            Colors.black.withValues(alpha: .12 + depth * .04),
          )
        : Colors.white.withValues(alpha: alpha);
    return GlassSpec(
      blur: 22,
      fill: fill,
      tint: scheme.primary.withValues(alpha: dark ? .030 : .018),
      // 只留一圈细亮边，不再铺大面积白色反光：玻璃靠边线立起来，不靠发白。
      highlight: Colors.white.withValues(alpha: dark ? .16 : .85),
      border: (dark ? Colors.white : Colors.black)
          .withValues(alpha: dark ? .05 : .07),
      sheen: dark ? .018 : .06,
      refraction: dark ? .16 : .04,
      shadow: <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? .24 : .10),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ],
    );
  }
}

/// 背景透过滤镜里的饱和度提升：玻璃后的颜色更“透”，不会糊成一片灰白。
const List<double> _kSaturate = <double>[
  1.275, -0.250, -0.025, 0, 0, //
  -0.075, 1.100, -0.025, 0, 0, //
  -0.075, -0.250, 1.325, 0, 0, //
  0, 0, 0, 1, 0,
];

/// 液态玻璃面板：超椭圆裁切 + 背景模糊 + 高光描边 + 顶部反光。
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.level = SurfaceLevel.card,
    this.radius = CardCorner.desktop,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.shadows = true,
  });

  final Widget child;
  final SurfaceLevel level;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool shadows;

  @override
  Widget build(BuildContext context) {
    final spec = GlassSpec.of(context, level);
    final shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
    );

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          splashColor: spec.highlight.withValues(alpha: .10),
          highlightColor: spec.highlight.withValues(alpha: .05),
          child: content,
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(radius)),
        boxShadow: shadows ? spec.shadow : null,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ui.ImageFilter.compose(
            outer: ui.ImageFilter.blur(sigmaX: spec.blur, sigmaY: spec.blur),
            inner: const ColorFilter.matrix(_kSaturate),
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: spec.fillColor,
              border: Border(
                top: BorderSide(color: spec.highlight, width: 1),
                left: BorderSide(
                  color: spec.highlight.withValues(
                    alpha: spec.highlight.a * .55,
                  ),
                  width: 1,
                ),
                right: BorderSide(color: spec.border, width: 1),
                bottom: BorderSide(color: spec.border, width: 1),
              ),
            ),
            child: Stack(
              fit: StackFit.passthrough,
              children: <Widget>[
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: const Alignment(0, -.82),
                          colors: <Color>[
                            Colors.white.withValues(alpha: spec.sheen),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: const Alignment(0, .55),
                          end: Alignment.bottomCenter,
                          colors: <Color>[
                            Colors.transparent,
                            Colors.black.withValues(alpha: spec.refraction),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                content,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 页面背后的光场：玻璃要有东西可以折射。
///
/// 有桌面壁纸时把壁纸原图铺满、大幅虚化并压一层底色——等于把窗口后面的
/// 画面搬进来做真实的「窗口背景模糊」，玻璃卡片再在其上二次模糊。
/// 拿不到壁纸（测试、非 Windows、纯色）时退回低强度光晕，强度仍 ≤ 30%。
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key, this.wallpaper});

  /// 桌面壁纸原图；null 表示用兜底光晕。
  final Uint8List? wallpaper;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    // 浅色底压深并掺一点主色：白色玻璃才有“浮在介质上”的反差，
    // 否则在近白底上玻璃和背景几乎同色，看着就是一块白板。
    final base = dark
        ? scheme.surfaceOf(SurfaceLevel.page)
        : Color.alphaBlend(
            scheme.onSurface.withValues(alpha: .09),
            scheme.surfaceContainerHighest,
          );

    final bytes = wallpaper;
    if (bytes != null) {
      return IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(color: base),
            // 放大 1.2 倍再模糊，避免边缘透出没糊到的硬边。
            Transform.scale(
              scale: 1.2,
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 42, sigmaY: 42),
                child: Image.memory(
                  bytes,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  filterQuality: FilterQuality.low,
                ),
              ),
            ),
            ColoredBox(
              color: scheme.surface.withValues(alpha: dark ? .60 : .70),
            ),
          ],
        ),
      );
    }

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ColoredBox(color: base),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-1.05, -1.0),
                radius: 1.35,
                colors: <Color>[
                  scheme.primary.withValues(alpha: dark ? .20 : .30),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.1, 1.15),
                radius: 1.25,
                colors: <Color>[
                  (dark ? Colors.white : scheme.onSurface)
                      .withValues(alpha: dark ? .05 : .07),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
