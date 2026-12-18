import 'package:flutter/material.dart';

import '../../models/log_entry.dart';
import '../../ui/components/app_card.dart';
import '../../ui/components/log_row.dart';
import '../../ui/theme/shape.dart';
import '../../ui/theme/typography.dart';

/// 最近三条认证记录。
class RecentLogs extends StatelessWidget {
  const RecentLogs(
      {super.key, required this.entries, required this.onOpenLogs});

  final List<LogEntry> entries;
  final VoidCallback onOpenLogs;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final recent = entries.take(3).toList(growable: false);

    return AppCard(
      radius: CardCorner.sharp,
      padding: const EdgeInsets.only(top: 4, bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
            child: SectionHeader(
              title: '最近记录',
              trailing: TextButton(
                onPressed: onOpenLogs,
                child: const Text('查看全部'),
              ),
            ),
          ),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Text(
                '暂无认证记录',
                style: AppTextStyle.footnote.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            )
          else
            for (var i = 0; i < recent.length; i++)
              LogRow(
                entry: recent[i],
                showDivider: i != recent.length - 1,
              ),
        ],
      ),
    );
  }
}
