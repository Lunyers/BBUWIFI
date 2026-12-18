import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../ui/glass.dart';
import '../../ui/surface.dart';
import 'destinations.dart';

/// 移动端底部导航：液态玻璃浮层（模糊 + 半透明填充 + 顶部高光），三栏，选中图标用主色。
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final ShellPage selected;
  final ValueChanged<ShellPage> onSelected;

  @override
  Widget build(BuildContext context) {
    final spec = GlassSpec.of(context, SurfaceLevel.card);

    return ClipRect(
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: spec.blur, sigmaY: spec.blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: spec.fillColor,
            border: Border(
              top: BorderSide(color: spec.highlight.withValues(alpha: .18)),
            ),
          ),
          child: NavigationBar(
            selectedIndex: selected.index,
            onDestinationSelected: (index) =>
                onSelected(shellDestinations[index].page),
            destinations: [
              for (final destination in shellDestinations)
                NavigationDestination(
                  icon: Icon(destination.icon),
                  selectedIcon: Icon(destination.selectedIcon),
                  label: destination.label,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
