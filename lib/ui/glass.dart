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
    final alpha = (dark ? .055 : .52) + depth * (dark ? .035 : .10);
    return GlassSpec(
      blur: 22,
      fill: (dark ? Colors.white : Colors.white).withValues(alpha: alpha),
      tint: scheme.primary.withValues(alpha: dark ? .035 : .03),
      highlight: Colors.white.withValues(alpha: dark ? .26 : .85),
      border: (dark ? Colors.white : Colors.black)
          .withValues(alpha: dark ? .07 : .05),
      sheen: dark ? .055 : .18,
      shadow: <BoxShadow>[
        BoxShadow(
          color: Colors.black.withValues(alpha: dark ? .30 : .06),
          blurRadius: 30,
          offset: const Offset(0, 12),
        ),
      ],
    );
  }
}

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
          filter: ui.ImageFilter.blur(sigmaX: spec.blur, sigmaY: spec.blur),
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
                          end: const Alignment(0, .55),
                          colors: <Color>[
                            Colors.white.withValues(alpha: spec.sheen),
                            Colors.transparent,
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
/// 只在页面上铺两三团低强度光晕（主色 + 中性白），不是装饰色块：
/// 强度上限 12%，没有它玻璃就是一块死板的半透明。
class GlassBackdrop extends StatelessWidget {
  const GlassBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final base = scheme.surfaceOf(SurfaceLevel.page);

    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          ColoredBox(color: base),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-1.05, -1.0),
                radius: 1.5,
                colors: <Color>[
                  scheme.primary.withValues(alpha: dark ? .18 : .16),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(1.1, 1.15),
                radius: 1.4,
                colors: <Color>[
                  (dark ? Colors.white : scheme.secondary)
                      .withValues(alpha: dark ? .06 : .12),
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
