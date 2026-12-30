import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import 'app_icon.dart';
import 'bar_text.dart';
import 'cupertino_pill.dart';
import 'look.dart';
import 'shown_whole.dart';

/// What a tab in a [TabRow] looks like.
typedef TabFace = ({String name, AppIcon icon});

/// The tabs of one page, when there are too many for the width of a phone. They
/// move sideways.
class TabRow<T> extends StatelessWidget {
  const TabRow({
    required this.tabs,
    required this.open,
    required this.onOpen,
    required this.sides,
    super.key,
  });

  final Map<T, TabFace> tabs;
  final T open;
  final ValueChanged<T> onOpen;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) => ColoredBox(
    // The page moves on behind it.
    color: Theme.of(context).colorScheme.surface,
    child: usesCupertino(context)
        ? _cupertino(context)
        : _MaterialTabs(
            tabs.values.toList(),
            open: tabs.keys.toList().indexOf(open),
            onOpen: (index) => onOpen(tabs.keys.elementAt(index)),
            sides: sides,
          ),
  );

  Widget _cupertino(BuildContext context) {
    final place = MaterialLocalizations.of(context).tabLabel;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: sides,
      child: Semantics(
        role: SemanticsRole.tabBar,
        container: true,
        explicitChildNodes: true,
        child: Row(
          spacing: 8,
          children: [
            for (final (index, MapEntry(key: tab, value: face))
                in tabs.entries.indexed)
              ShownWhole(
                chosen: tab == open,
                child: MergeSemantics(
                  child: Semantics(
                    role: SemanticsRole.tab,
                    selected: tab == open,
                    child: Stack(
                      children: [
                        CupertinoPill(
                          face.name,
                          icon: face.icon,
                          chosen: tab == open,
                          onPressed: () => onOpen(tab),
                        ),
                        Semantics(
                          label: place(
                            tabIndex: index + 1,
                            tabCount: tabs.length,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Android's own tabs.
class _MaterialTabs extends StatefulWidget {
  const _MaterialTabs(
    this.tabs, {
    required this.open,
    required this.onOpen,
    required this.sides,
  });

  final List<TabFace> tabs;
  final int open;
  final ValueChanged<int> onOpen;
  final EdgeInsets sides;

  @override
  State<_MaterialTabs> createState() => _MaterialTabsState();
}

class _MaterialTabsState extends State<_MaterialTabs>
    with SingleTickerProviderStateMixin {
  late final _controller = TabController(
    length: widget.tabs.length,
    initialIndex: widget.open,
    vsync: this,
  );

  @override
  void didUpdateWidget(_MaterialTabs before) {
    super.didUpdateWidget(before);
    if (_controller.index != widget.open) _controller.animateTo(widget.open);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    const beside = 12.0;
    return Material(
      type: MaterialType.transparency,
      child: TabBar(
        controller: _controller,
        onTap: widget.onOpen,
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        // The first begins where the page does.
        padding: EdgeInsets.only(
          left: widget.sides.left - beside,
          right: widget.sides.right - beside,
        ),
        labelPadding: const EdgeInsets.symmetric(horizontal: beside),
        labelStyle: textTheme.labelLarge,
        labelColor: colors.secondary,
        unselectedLabelColor: colors.onSurfaceVariant,
        indicatorColor: colors.secondary,
        dividerColor: colors.outlineVariant,
        tabs: [
          // Android's own have one height, which large letters don't fit in.
          for (final (:name, :icon) in widget.tabs)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                spacing: 8,
                children: [
                  Icon(icon.material, size: 20),
                  // The bar gives the colour, which depends on what is open.
                  Builder(
                    builder: (context) => BarText(
                      name,
                      style: DefaultTextStyle.of(context).style,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
