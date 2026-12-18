import 'package:flutter/material.dart';

import '../../common/formatting.dart';
import '../../models/log_entry.dart';
import '../glass.dart';
import '../surface.dart';
import '../theme/color.dart';
import '../theme/shape.dart';
import '../theme/typography.dart';

/// 一条认证记录：状态点、等宽时间、设备 chip、消息。
class LogRow extends StatelessWidget {
  const LogRow({super.key, required this.entry, this.showDivider = false});

  final LogEntry entry;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final dot = entry.success ? palette.success : scheme.error;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                formatLogTime(entry.time),
                style: AppTextStyle.monoSmall.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              _DeviceChip(label: entry.device),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  entry.message,
                  style: AppTextStyle.subheadline.copyWith(
                    color: scheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 1,
            indent: 33,
            endIndent: 16,
            color: scheme.divider,
          ),
      ],
    );
  }
}

class _DeviceChip extends StatelessWidget {
  const _DeviceChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: GlassSpec.of(context, SurfaceLevel.inset).fillColor,
        borderRadius: const BorderRadius.all(Radius.circular(AppCorner.sm)),
      ),
      child: Text(
        label,
        style: AppTextStyle.caption2.copyWith(
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// 空状态：图标 + 标题 + 一句说明。
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
  });

  final IconData icon;
  final String title;
  final String? description;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: GlassSpec.of(context, SurfaceLevel.inset).fillColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: scheme.onSurfaceVariant, size: 26),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            style: AppTextStyle.headline.copyWith(color: scheme.onSurface),
          ),
          if (description != null) ...[
            const SizedBox(height: 4),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: AppTextStyle.footnote.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
