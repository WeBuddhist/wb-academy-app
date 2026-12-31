import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'buttons.dart';
import 'look.dart';

/// A page below a bar that leads back to [from], as the phone draws them. Shared
/// by the layouts of pages that a tab leads to.
class BarPage extends StatelessWidget {
  const BarPage({
    required this.from,
    required this.title,
    required this.body,
    this.mark,
    this.isBarPlain = false,
    super.key,
  });

  /// The name of the page before. Only an iPhone shows it.
  final String from;

  /// In the bar.
  final Widget? title;

  /// At the end of the bar, if there is one.
  final Widget? mark;

  /// Whether Android's bar keeps the colour of the page while that scrolls
  /// below it. An iPhone's shows it a little.
  final bool isBarPlain;

  /// On an iPhone this goes on behind the bar, unless it leaves out what the
  /// bar covers.
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final back = GoBack(to: from);
    if (!usesCupertino(context)) {
      return Scaffold(
        appBar: AppBar(
          leading: back,
          title: title,
          actions: [?mark],
          backgroundColor: isBarPlain
              ? Theme.of(context).colorScheme.surface
              : null,
          scrolledUnderElevation: isBarPlain ? 0 : null,
        ),
        body: body,
      );
    }
    return CupertinoPageScaffold(
      navigationBar: CupertinoNavigationBar(
        padding: EdgeInsetsDirectional.zero,
        leading: back,
        middle: title,
        trailing: mark,
        // The bars of the tabs don't move into the next one either.
        transitionBetweenRoutes: false,
      ),
      child: DefaultTextStyle(
        // Android's page gives texts a style by itself.
        style: Theme.of(context).textTheme.bodyMedium!,
        child: body,
      ),
    );
  }
}
