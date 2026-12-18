import 'package:flutter/material.dart';

import '../theme/color.dart';
import '../theme/shape.dart';

/// 主操作按钮：56 高液态玻璃胶囊，主色半透明填充 + 顶部高光 + 同色投影，
/// 进度时原地转圈，不改变整页配色。
class PrimaryAction extends StatelessWidget {
  const PrimaryAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool busy;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final dark = scheme.brightness == Brightness.dark;
    final enabled = onPressed != null;
    final shape = const RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(AppCorner.lg)),
    );
    // 深色主题的 primary 是浅色调（tone 80），直接当填充会发灰发飘；
    // 取 inversePrimary（同一 seed 的 tone 40）做填充，才有饱和的主操作色。
    final base = dark ? scheme.inversePrimary : scheme.primary;
    final fill = base.withValues(alpha: enabled ? .90 : .40);
    final foreground = onColorFor(base);

    final button = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(AppCorner.lg)),
        boxShadow: enabled
            ? <BoxShadow>[
                BoxShadow(
                  color: scheme.primary.withValues(alpha: dark ? .30 : .22),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: Material(
          color: fill,
          child: InkWell(
            onTap: onPressed,
            customBorder: shape,
            splashColor: Colors.white.withValues(alpha: .18),
            child: Stack(
              children: <Widget>[
                // 顶部镜面高光：一条从白到透明的细带，玻璃感的来源。
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: const Alignment(0, -.15),
                          colors: <Color>[
                            Colors.white.withValues(alpha: dark ? .14 : .22),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 56,
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (busy)
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else if (icon != null)
                          Icon(icon, size: 20, color: foreground),
                        if (busy || icon != null) const SizedBox(width: 8),
                        Text(
                          label,
                          style: textTheme.titleMedium?.copyWith(
                            color: foreground,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
