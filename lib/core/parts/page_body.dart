import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';
import 'page_behind_bar.dart';

/// What scrolls on a page: what [slivers] makes with the space to leave on both
/// sides, and some space at the end.
class PageBody extends StatelessWidget {
  const PageBody({
    required this.slivers,
    this.bar,
    this.top = 0,
    this.onRefresh,
    super.key,
  });

  final List<Widget> Function(EdgeInsets sides) slivers;

  /// Makes a bar that is a part of the page, as Cupertino's large one. It leaves
  /// the space above by itself.
  final Widget Function(EdgeInsets sides)? bar;

  /// The space above if there is no [bar], besides what a bar over the page
  /// covers.
  final double top;

  /// What happens when the learner pulls the page down, if anything.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final edges = MediaQuery.paddingOf(context);
      final sides = _sides(screen.maxWidth, edges);
      final bar = this.bar?.call(sides);
      final refresh = onRefresh;
      final cupertino = usesCupertino(context);
      final pull = cupertino && refresh != null
          ? CupertinoSliverRefreshControl(onRefresh: refresh)
          : null;
      final page = PageBehindBar(
        above: bar == null ? edges.top : 0,
        // Can be pulled down even if everything fits.
        physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (bar != null) ...[
            bar,
            ?pull,
          ] else
            SliverPadding(
              padding: EdgeInsets.only(top: edges.top + top),
              // After the space, it couldn't tell that the page is pulled down.
              sliver: pull,
            ),
          ...slivers(sides),
          SliverPadding(padding: EdgeInsets.only(top: 24 + edges.bottom)),
        ],
      );
      return cupertino || refresh == null
          ? page
          : RefreshIndicator(onRefresh: refresh, child: page);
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
