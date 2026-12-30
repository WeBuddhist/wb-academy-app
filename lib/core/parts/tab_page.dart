import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'bar_text.dart';
import 'heading.dart';
import 'look.dart';
import 'page_body.dart';

/// The layout of the page of each tab: its [title], and below it what [slivers]
/// makes with the space to leave on both sides.
class TabPage extends StatelessWidget {
  const TabPage({
    required this.title,
    required this.slivers,
    this.onRefresh,
    super.key,
  });

  final String title;
  final List<Widget> Function(EdgeInsets sides) slivers;

  /// What happens when the learner pulls the page down, if anything.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) =>
      usesCupertino(context) ? _cupertino(context) : _material(context);

  /// The page goes on behind the bars, which show it a little.
  Widget _cupertino(BuildContext context) {
    final styles = CupertinoTheme.of(context).textTheme;
    // The bar leaves this much itself.
    final byBar = 16 + MediaQuery.paddingOf(context).left;
    return CupertinoPageScaffold(
      child: PageBody(
        bar: (sides) => CupertinoSliverNavigationBar(
          largeTitle: Padding(
            padding: EdgeInsets.only(left: sides.left - byBar),
            child: Heading(
              child: BarText(title, style: styles.navLargeTitleTextStyle),
            ),
          ),
          middle: Heading(
            child: BarText(title, style: styles.navTitleTextStyle),
          ),
          alwaysShowMiddle: false,
          // Each tab has a bar, and only one could move to the next page.
          transitionBetweenRoutes: false,
        ),
        onRefresh: onRefresh,
        slivers: slivers,
      ),
    );
  }

  /// The page goes on behind the tabs.
  Widget _material(BuildContext context) => SafeArea(
    bottom: false,
    child: PageBody(
      onRefresh: onRefresh,
      slivers: (sides) => [
        PagePart(
          sides: sides,
          top: 24,
          child: Heading(
            child: Text(
              title,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
          ),
        ),
        ...slivers(sides),
      ],
    ),
  );
}
