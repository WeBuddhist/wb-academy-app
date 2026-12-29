import 'dart:math';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'look.dart';

/// The layout of the page of each tab: its [title], and below it what [slivers]
/// makes with the space to leave on both sides.
class TabPage extends StatelessWidget {
  const TabPage({
    required this.title,
    required this.slivers,
    this.onRefresh,
    super.key,
  });

  /// A tablet leaves space on both sides.
  static const _widest = 800.0;
  static const _side = 16.0;

  final String title;
  final List<Widget> Function(EdgeInsets sides) slivers;

  /// What happens when the learner pulls the page down, if anything.
  final Future<void> Function()? onRefresh;

  /// Can be pulled down even if everything fits.
  ScrollPhysics? get _physics =>
      onRefresh == null ? null : const AlwaysScrollableScrollPhysics();

  static double _space(double width) => max(_side, (width - _widest) / 2);

  @override
  Widget build(BuildContext context) =>
      usesCupertino(context) ? _cupertino(context) : _material(context);

  /// The page goes on behind the bars, which show it a little.
  Widget _cupertino(BuildContext context) => CupertinoPageScaffold(
    child: LayoutBuilder(
      builder: (context, screen) {
        final edges = MediaQuery.paddingOf(context);
        final space = _space(screen.maxWidth - edges.horizontal);
        final styles = CupertinoTheme.of(context).textTheme;
        return CustomScrollView(
          physics: _physics,
          slivers: [
            CupertinoSliverNavigationBar(
              largeTitle: Padding(
                // The bar has the first 16 already.
                padding: EdgeInsetsDirectional.only(start: space - _side),
                child: _inBar(styles.navLargeTitleTextStyle),
              ),
              middle: _inBar(styles.navTitleTextStyle),
              alwaysShowMiddle: false,
              // Each tab has a bar, and only one could move to the next page.
              transitionBetweenRoutes: false,
            ),
            if (onRefresh case final refresh?)
              CupertinoSliverRefreshControl(onRefresh: refresh),
            ...slivers(
              EdgeInsets.only(
                left: edges.left + space,
                right: edges.right + space,
              ),
            ),
            SliverPadding(padding: EdgeInsets.only(top: 24 + edges.bottom)),
          ],
        );
      },
    ),
  );

  /// The title, in the middle of its line. Tibetan otherwise stands so high in
  /// it that the bar cuts off the vowels.
  Text _inBar(TextStyle style) => Text(
    title,
    strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
  );

  Widget _material(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, screen) {
        final sides = EdgeInsets.symmetric(horizontal: _space(screen.maxWidth));
        final page = CustomScrollView(
          physics: _physics,
          slivers: [
            SliverPadding(
              padding: sides.copyWith(top: 24),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.headlineLarge,
                  ),
                ),
              ),
            ),
            ...slivers(sides),
            const SliverPadding(padding: EdgeInsets.only(top: 24)),
          ],
        );
        return switch (onRefresh) {
          final refresh? => RefreshIndicator(onRefresh: refresh, child: page),
          null => page,
        };
      },
    ),
  );
}
