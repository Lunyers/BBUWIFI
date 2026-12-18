import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../common/formatting.dart';
import '../providers/app_controller.dart';
import '../ui/components/app_card.dart';
import '../ui/components/app_dialog.dart';
import '../ui/components/log_row.dart';
import '../ui/components/page_scaffold.dart';
import '../ui/icons.dart';
import '../ui/theme/color.dart';
import 'shell/page_content.dart';

/// 记录页：最近 50 条认证记录，支持复制与清空。
class LogsPage extends StatelessWidget {
  const LogsPage({super.key, required this.controller});

  final AppController controller;

  Future<void> _copy(BuildContext context) async {
    final entries = controller.logs.entries;
    if (entries.isEmpty) {
      _snack(context, '暂无记录可复制');
      return;
    }
    final text = entries
        .map(
          (entry) =>
              '${formatLogTime(entry.time)}\t${entry.device}\t${entry.message}'
              '${entry.detail.isEmpty ? '' : '\n\t\t${entry.detail}'}',
        )
        .join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) _snack(context, '已复制 ${entries.length} 条记录');
  }

  Future<void> _clear(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: AppIcons.clear,
      title: '清空认证记录',
      message: '将删除本机保存的全部认证记录，此操作不可撤销。',
      confirmLabel: '清空',
      destructive: true,
    );
    if (!confirmed) return;
    await controller.logs.clear();
    if (context.mounted) _snack(context, '日志已清除');
  }

  void _snack(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = AppPalette.of(context);
    final entries = controller.logs.entries.take(50).toList(growable: false);

    return PageScaffold(
      title: '记录',
      actions: [
        IconButton(
          onPressed: () => _copy(context),
          tooltip: '复制记录',
          icon: Icon(AppIcons.copy, size: 20, color: scheme.onSurfaceVariant),
        ),
        IconButton(
          onPressed: entries.isEmpty ? null : () => _clear(context),
          tooltip: '清空记录',
          icon: Icon(
            AppIcons.clear,
            size: 20,
            color: entries.isEmpty
                ? scheme.onSurfaceVariant.withValues(alpha: .4)
                : palette.destructive,
          ),
        ),
      ],
      child: PageContent(
        maxWidth: 960,
        children: [
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: entries.isEmpty
                ? const EmptyState(
                    icon: AppIcons.empty,
                    title: '暂无认证记录',
                    description: '完成一次认证后，结果会保存在这里。',
                  )
                : Column(
                    children: [
                      for (var i = 0; i < entries.length; i++)
                        LogRow(
                          entry: entries[i],
                          showDivider: i != entries.length - 1,
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
