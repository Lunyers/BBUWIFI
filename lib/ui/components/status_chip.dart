import 'package:flutter/material.dart';

import '../surface.dart';
import '../theme/color.dart';
import '../theme/shape.dart';
import '../theme/typography.dart';

/// 状态语义。
enum StatusTone { success, warning, error, progress, neutral }

/// 状态胶囊：状态色只出现在这里，不染整张卡片。
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.label, required this.tone});

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final (bg, fg) = switch (tone) {
      StatusTone.success => (palette.successContainer, palette.success),
      StatusTone.warning => (palette.warningContainer, palette.warning),
      StatusTone.error => (scheme.errorContainer, scheme.error),
      StatusTone.progress => (
          scheme.surfaceOf(SurfaceLevel.inset),
          scheme.primary,
        ),
      StatusTone.neutral => (
          scheme.surfaceOf(SurfaceLevel.inset),
          scheme.onSurfaceVariant,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        // 玻璃上的状态胶囊：底色半透明 + 同色细描边，避免一块死色压住玻璃质感。
        color: bg.withValues(
          alpha: scheme.brightness == Brightness.dark ? .40 : .60,
        ),
        border: Border.all(color: fg.withValues(alpha: .22)),
        borderRadius: const BorderRadius.all(Radius.circular(AppCorner.full)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tone == StatusTone.progress) ...[
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(strokeWidth: 1.6, color: fg),
            ),
            const SizedBox(width: 6),
          ] else ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: fg, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: AppTextStyle.caption1.copyWith(
              color: fg,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
