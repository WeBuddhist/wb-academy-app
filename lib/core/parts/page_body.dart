import 'dart:math';

import 'package:flutter/widgets.dart';

import 'page_behind_bar.dart';

/// What scrolls on a page: what [slivers] makes with the space to leave on both
/// sides, and some space at the end.
class PageBody extends StatelessWidget {
  const PageBody({required this.slivers, this.top, this.physics, super.key});

  final List<Widget> Function(EdgeInsets sides) slivers;

  /// The space above, besides what a bar over the page covers. Null if the first
  /// of the [slivers] leaves that space by itself, as Cupertino's large bar does.
  final double? top;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final edges = MediaQuery.paddingOf(context);
      return PageBehindBar(
        physics: physics,
        slivers: [
          if (top case final top?)
            SliverPadding(padding: EdgeInsets.only(top: edges.top + top)),
          ...slivers(_sides(screen.maxWidth, edges)),
          SliverPadding(padding: EdgeInsets.only(top: 24 + edges.bottom)),
        ],
      );
    },
  );

  /// The space to leave on both sides of a page of this [width]. [edges] can't be
  /// used, such as beside the camera of a phone held sideways. A tablet leaves
  /// more.
  static EdgeInsets _sides(double width, EdgeInsets edges) {
    const widest = 800.0;
    const least = 16.0;
    final space = max(least, (width - edges.horizontal - widest) / 2);
    return EdgeInsets.only(
      left: edges.left + space,
      right: edges.right + space,
    );
  }
}

/// A part of a [PageBody] that is one thing, not a list.
class PagePart extends StatelessWidget {
  const PagePart({
    required this.sides,
    required this.child,
    this.top = 0,
    this.bottom = 0,
    super.key,
  });

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;
  final double top;
  final double bottom;
  final Widget child;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: sides.copyWith(top: top, bottom: bottom),
    sliver: SliverToBoxAdapter(child: child),
  );
}
