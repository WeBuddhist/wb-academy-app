import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../motion.dart';
import '../theme.dart';
import 'bar_page.dart';
import 'bar_text.dart';
import 'look.dart';
import 'page_body.dart';

/// The layout of a page that a tab leads to: a bar that leads back to [from],
/// and below it what [slivers] makes with the space to leave on both sides.
class NextPage extends StatefulWidget {
  const NextPage({
    required this.from,
    required this.slivers,
    this.title,
    this.titleOnPage,
    this.onRefresh,
    super.key,
  });

  /// The name of the page before. Only an iPhone shows it.
  final String from;

  /// In the bar.
  final String? title;

  /// Where the page itself has its [title], if it does. The bar then has it only
  /// once that one has scrolled away.
  final GlobalKey? titleOnPage;
  final List<Widget> Function(EdgeInsets sides) slivers;

  /// What happens when the learner pulls the page down, if anything.
  final Future<void> Function()? onRefresh;

  @override
  State<NextPage> createState() => _NextPageState();
}

class _NextPageState extends State<NextPage> {
  late bool _hasTitleInBar = widget.titleOnPage == null;

  bool _onChange(Notification change) {
    final (page, depth) = switch (change) {
      ScrollNotification() => (change.context, change.depth),
      // A page that gets shorter can move without anyone scrolling.
      ScrollMetricsNotification() => (change.context, change.depth),
      _ => (null, null),
    };
    // Not something on the page that scrolls by itself.
    if (widget.titleOnPage != null && depth == 0) {
      // The page can still be moving things until then.
      WidgetsBinding.instance.addPostFrameCallback((_) => _look(page));
    }
    return false;
  }

  /// Finds out whether the title has scrolled away, on the [page] that scrolls.
  void _look(BuildContext? page) {
    final title = widget.titleOnPage?.currentContext?.findRenderObject();
    if (!mounted || page == null || !page.mounted || title is! RenderBox) {
      return;
    }
    final end = title.localToGlobal(
      Offset(0, title.size.height),
      ancestor: page.findRenderObject(),
    );
    final isGone = end.dy <= MediaQuery.paddingOf(page).top;
    if (isGone != _hasTitleInBar) setState(() => _hasTitleInBar = isGone);
  }

  /// Makes the title in the bar. [style] is that of the bar.
  Widget? _title(BuildContext context, TextStyle? style) {
    final title = widget.title;
    if (title == null) return null;
    if (widget.titleOnPage != null) {
      return AnimatedSwitcher(
        duration: motion(context, quick),
        child: !_hasTitleInBar
            ? const SizedBox.shrink()
            // A screen reader finds the one on the page.
            : ExcludeSemantics(
                child: style == null
                    ? Text(
                        title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium!
                            .forNames,
                      )
                    : BarText(title, style: style),
              ),
      );
    }
    return BarTitle(title);
  }

  @override
  Widget build(BuildContext context) {
    final isCupertino = usesCupertino(context);
    final page = NotificationListener(
      onNotification: _onChange,
      child: PageBody(
        // An iPhone's page goes on behind the bar, which shows it a little.
        top: isCupertino ? 8 : 0,
        onRefresh: widget.onRefresh,
        slivers: widget.slivers,
      ),
    );
    return BarPage(
      from: widget.from,
      title: _title(
        context,
        isCupertino
            ? CupertinoTheme.of(context).textTheme.navTitleTextStyle
            : null,
      ),
      // Something stays below this one and keeps its colour, so it does too.
      isBarPlain: widget.titleOnPage != null,
      // The page goes on behind the phone's own line at the bottom.
      body: isCupertino ? page : SafeArea(bottom: false, child: page),
    );
  }
}
