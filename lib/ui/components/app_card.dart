import 'package:flutter/material.dart';

import '../glass.dart';
import '../surface.dart';
import '../theme/shape.dart';
import '../theme/typography.dart';

/// 内容卡片：液态玻璃面板（超椭圆 + 模糊 + 高光描边），可按压。
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.level = SurfaceLevel.card,
    this.radius,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final SurfaceLevel level;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width > 600;
    final r = radius ?? (wide ? CardCorner.desktop : CardCorner.mobile);

    return SurfaceScope(
      level: level,
      child: GlassPanel(
        level: level,
        radius: r,
        padding: padding,
        onTap: onTap,
        child: child,
      ),
    );
  }
}

/// 分组标题：标题 + 可选说明，不带彩色图标底。
class SectionHeader extends StatelessWidget {
  const SectionHeader(
      {super.key, required this.title, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyle.headline.copyWith(color: scheme.onSurface),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: AppTextStyle.footnote.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}
