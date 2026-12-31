import 'package:cupertino_ui/cupertino_ui.dart';

import 'heading.dart';
import 'look.dart';

/// Text in a bar or beside an icon, in the middle of its line. Tibetan otherwise
/// stands so high in it that a bar cuts off the vowels.
class BarText extends StatelessWidget {
  const BarText(this.text, {required this.style, super.key});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: style,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    strutStyle: StrutStyle.fromTextStyle(style, forceStrutHeight: true),
  );
}

/// The name of a page in the bar above it.
class BarTitle extends StatelessWidget {
  const BarTitle(this.title, {this.style, super.key});

  final String title;

  /// On Android, if it isn't that of the bar.
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => usesCupertino(context)
      ? Heading(
          child: BarText(
            title,
            style: CupertinoTheme.of(context).textTheme.navTitleTextStyle,
          ),
        )
      // The bar says already that this is a heading and names the page. A whole
      // Heading in it would come between the two.
      : Semantics(headingLevel: 1, child: Text(title, style: style));
}
