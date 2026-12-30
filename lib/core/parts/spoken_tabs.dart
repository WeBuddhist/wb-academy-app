import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// Tells a screen reader that [child] is a row of tabs, each a [SpokenTab].
class SpokenTabs extends StatelessWidget {
  const SpokenTabs({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    role: SemanticsRole.tabBar,
    container: true,
    explicitChildNodes: true,
    child: child,
  );
}

/// Tells a screen reader that [child] is a tab, which one of how many, and
/// whether it is open.
class SpokenTab extends StatelessWidget {
  const SpokenTab({
    required this.index,
    required this.count,
    required this.isOpen,
    required this.child,
    super.key,
  });

  /// From 0.
  final int index;
  final int count;
  final bool isOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      role: SemanticsRole.tab,
      selected: isOpen,
      child: Stack(
        children: [
          child,
          Semantics(
            label: MaterialLocalizations.of(context)
                .tabLabel(tabIndex: index + 1, tabCount: count),
          ),
        ],
      ),
    ),
  );
}
