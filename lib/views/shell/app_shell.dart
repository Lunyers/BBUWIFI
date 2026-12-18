import 'package:flutter/material.dart';

import '../../providers/app_scope.dart';
import '../../ui/glass.dart';
import '../logs_page.dart';
import '../settings_page.dart';
import '../status_page.dart';
import 'app_bottom_nav.dart';
import 'app_sidebar.dart';
import 'destinations.dart';

/// 响应式壳层：<=600 底部导航，601–840 图标侧栏，>840 完整侧栏。
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  ShellPage _page = ShellPage.status;

  void _select(ShellPage page) {
    if (page == _page) return;
    setState(() => _page = page);
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final wallpaper = controller.wallpaperBytes;
    final width = MediaQuery.sizeOf(context).width;
    final compact = width > 600 && width <= 840;
    final mobile = width <= 600;

    final pages = IndexedStack(
      index: _page.index,
      children: [
        StatusPage(
          onOpenSettings: () => _select(ShellPage.settings),
          onOpenLogs: () => _select(ShellPage.logs),
        ),
        SettingsPage(controller: controller),
        LogsPage(controller: controller),
      ],
    );

    if (mobile) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            GlassBackdrop(wallpaper: wallpaper),
            pages,
          ],
        ),
        bottomNavigationBar: AppBottomNav(
          selected: _page,
          onSelected: _select,
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          GlassBackdrop(wallpaper: wallpaper),
          Row(
            children: [
              AppSidebar(
                compact: compact,
                selected: _page,
                onSelected: _select,
              ),
              Expanded(child: pages),
            ],
          ),
        ],
      ),
    );
  }
}
