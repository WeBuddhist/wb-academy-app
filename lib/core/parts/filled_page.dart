import 'package:material_ui/material_ui.dart';

import '../announce.dart';
import '../theme.dart';
import 'bar_page.dart';
import 'bar_text.dart';

/// The layout of a page with something that scrolls by itself, such as a web
/// page. It has all the space between [top] and [bottom], and that of [bottom]
/// too while someone types. The bar leads back to [from].
class FilledPage extends StatelessWidget {
  const FilledPage({
    required this.from,
    required this.title,
    required this.body,
    required this.bottom,
    this.isTitleLive = false,
    this.mark,
    this.top,
    super.key,
  });

  /// The name of the page before. Only an iPhone shows it.
  final String from;

  /// In the bar.
  final String title;

  /// Whether the [title] is a [LiveRegion].
  final bool isTitleLive;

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
  Widget build(BuildContext context) => BarPage(
    from: from,
    title: LiveRegion(
      isLive: isTitleLive,
      child: BarTitle(
        title,
        style: Theme.of(context).textTheme.titleMedium!.forNames,
      ),
    ),
    mark: switch (mark) {
      final mark? => Padding(
        padding: const EdgeInsetsDirectional.only(start: 8, end: 16),
        child: mark,
      ),
      null => null,
    },
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (top case final top?) _beside(top),
          Expanded(child: body),
          // The keyboard leaves little space. This is outside the page, which
          // no longer says what covers it.
          if (MediaQuery.viewInsetsOf(context).bottom == 0) _beside(bottom),
        ],
      ),
    ),
  );
}
