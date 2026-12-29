import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'look.dart';

/// The bar at the bottom with the tabs. [open] is the one open now.
class PageTabs extends StatelessWidget {
  const PageTabs({
    required this.tabs,
    required this.open,
    required this.onOpen,
    super.key,
  });

  final List<PageTab> tabs;
  final int open;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) =>
      usesCupertino(context) ? _cupertino(context) : _material(context);

  Widget _cupertino(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final label = CupertinoTheme.of(context).textTheme.tabLabelTextStyle;
    // The iPhone's own don't grow. These do a little, as on Android.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: CupertinoTabBar(
        currentIndex: open,
        onTap: onOpen,
        // Tibetan is higher than the 16 that Cupertino counts on.
        height: 34 + max(16, scaler.scale(label.fontSize!) * label.height!),
        inactiveColor: switch (colors.brightness) {
          Brightness.light => colors.outline,
          Brightness.dark => colors.onSurfaceVariant,
        },
        border: Border(top: BorderSide(color: colors.outlineVariant, width: 0)),
        items: [
          for (final tab in tabs)
            BottomNavigationBarItem(
              icon: Icon(tab.icon.of(context)),
              activeIcon: Icon(tab.openIcon.of(context)),
              label: tab.label,
            ),
        ],
      ),
    );
  }

  Widget _material(BuildContext context) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      border: Border(
        top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
    ),
    child: NavigationBar(
      selectedIndex: open,
      onDestinationSelected: onOpen,
      destinations: [
        for (final tab in tabs)
          NavigationDestination(
            icon: Icon(tab.icon.of(context)),
            selectedIcon: Icon(tab.openIcon.of(context)),
            label: tab.label,
          ),
      ],
    ),
  );
}

/// One of the [PageTabs]. [openIcon] shows while its page is open.
class PageTab {
  const PageTab({
    required this.label,
    required this.icon,
    required this.openIcon,
  });

  final String label;
  final AppIcon icon;
  final AppIcon openIcon;
}
