import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'bar_text.dart';
import 'buttons.dart';
import 'look.dart';

/// The layout of a page with something that scrolls by itself, such as a web
/// page. It has all the space between [top] and [bottom]. The bar leads back to
/// [from].
class FilledPage extends StatelessWidget {
  const FilledPage({
    required this.from,
    required this.title,
    required this.body,
    required this.bottom,
    this.mark,
    this.top,
    super.key,
  });

  /// The name of the page before. Only an iPhone shows it.
  final String from;

  /// In the bar.
  final String title;

  /// At the end of the bar, if there is one.
  final Widget? mark;

  /// Below the bar, if there is something.
  final Widget? top;
  final Widget body;
  final Widget bottom;

  /// With very large letters, these would leave the page no space.
  static Widget _beside(Widget child) =>
      MediaQuery.withClampedTextScaling(maxScaleFactor: 1.3, child: child);

  @override
  Widget build(BuildContext context) {
    final ThemeData(:textTheme) = Theme.of(context);
    final back = GoBack(to: from);
    final mark = switch (this.mark) {
      final mark? => Padding(
        padding: const EdgeInsetsDirectional.only(start: 8, end: 16),
        child: mark,
      ),
      null => null,
    };
    final page = SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (top case final top?) _beside(top),
          Expanded(child: body),
          _beside(bottom),
        ],
      ),
    );
    return usesCupertino(context)
        ? CupertinoPageScaffold(
            navigationBar: CupertinoNavigationBar(
              padding: EdgeInsetsDirectional.zero,
              leading: back,
              middle: BarTitle(title),
              trailing: mark,
              transitionBetweenRoutes: false,
            ),
            child: DefaultTextStyle(style: textTheme.bodyMedium!, child: page),
          )
        : Scaffold(
            appBar: AppBar(
              leading: back,
              title: BarTitle(title, style: textTheme.titleMedium!.forNames),
              actions: [?mark],
            ),
            body: page,
          );
  }
}
