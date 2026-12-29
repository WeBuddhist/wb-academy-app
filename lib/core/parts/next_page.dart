import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'bar_text.dart';
import 'buttons.dart';
import 'heading.dart';
import 'look.dart';
import 'page_sides.dart';

/// The layout of a page that a tab leads to: a bar that leads back to [from],
/// and below it what [slivers] makes with the space to leave on both sides.
class NextPage extends StatelessWidget {
  const NextPage({
    required this.from,
    required this.slivers,
    this.title,
    super.key,
  });

  /// The name of the page before. Only an iPhone shows it.
  final String from;

  /// In the bar, if the page doesn't say itself what it is.
  final String? title;
  final List<Widget> Function(EdgeInsets sides) slivers;

  @override
  Widget build(BuildContext context) {
    final back = GoBack(to: from);
    if (!usesCupertino(context)) {
      return Scaffold(
        appBar: AppBar(
          leading: back,
          title: switch (title) {
            // The bar says already that this is a heading and names the page. A
            // whole Heading in it would come between the two.
            final title? => Semantics(headingLevel: 1, child: Text(title)),
            null => null,
          },
        ),
        body: SafeArea(child: _Slivers(slivers)),
      );
    }
    final style = CupertinoTheme.of(context).textTheme.navTitleTextStyle;
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        padding: EdgeInsetsDirectional.zero,
        leading: back,
        middle: switch (title) {
          final title? => Heading(child: BarText(title, style: style)),
          null => null,
        },
        // The bars of the tabs don't move into the next one either.
        transitionBetweenRoutes: false,
      ),
      // The page goes on behind the bar, which shows it a little.
      child: _Slivers(slivers, top: 8),
    );
  }
}

class _Slivers extends StatelessWidget {
  const _Slivers(this.slivers, {this.top = 0});

  final List<Widget> Function(EdgeInsets sides) slivers;

  /// The space between the bar and the page.
  final double top;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final edges = MediaQuery.paddingOf(context);
      return CustomScrollView(
        slivers: [
          SliverPadding(padding: EdgeInsets.only(top: edges.top + top)),
          ...slivers(pageSides(screen.maxWidth, edges)),
          SliverPadding(padding: EdgeInsets.only(top: 24 + edges.bottom)),
        ],
      );
    },
  );
}
