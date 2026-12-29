import 'package:cupertino_ui/cupertino_ui.dart';

/// Text in one of Cupertino's bars, in the middle of its line. Tibetan otherwise
/// stands so high in it that the bar cuts off the vowels.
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
