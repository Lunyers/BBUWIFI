import 'package:flutter/material.dart';

import '../surface.dart';
import '../theme/color.dart';
import '../theme/shape.dart';
import '../theme/typography.dart';

/// 横幅语义：成功、失败、进行中、普通提示。
enum ResultTone { success, failure, progress, neutral }

/// 认证结果横幅：状态色只出现在这里，不把整张卡片染色。
class ResultBanner extends StatelessWidget {
  const ResultBanner({super.key, required this.message, required this.tone});

  final String? message;
  final ResultTone tone;

  @override
  Widget build(BuildContext context) {
    final message = this.message;
    if (message == null) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final (bg, fg, icon) = switch (tone) {
      ResultTone.success => (
          palette.successContainer,
          palette.success,
          Icons.check_circle_rounded,
        ),
      ResultTone.failure => (
          scheme.errorContainer,
          scheme.error,
          Icons.error_outline_rounded,
        ),
      ResultTone.progress => (
          scheme.surfaceOf(SurfaceLevel.inset),
          scheme.onSurfaceVariant,
          Icons.hourglass_top_rounded,
        ),
      ResultTone.neutral => (
          scheme.surfaceOf(SurfaceLevel.inset),
          scheme.onSurfaceVariant,
          Icons.info_outline_rounded,
        ),
    };

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SizeTransition(sizeFactor: animation, child: child),
      ),
      child: Container(
        key: ValueKey<String>('${tone.name}:$message'),
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg.withValues(
            alpha: scheme.brightness == Brightness.dark ? .36 : .58,
          ),
          border: Border.all(color: fg.withValues(alpha: .20)),
          borderRadius: const BorderRadius.all(Radius.circular(AppCorner.md)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: fg, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: AppTextStyle.footnote.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
