import 'package:flutter/widgets.dart';

/// The words of a row, with a [picture] before them. With very large letters it is
/// above them, or they would have too little width.
class BesidePicture extends StatelessWidget {
  const BesidePicture(this.picture, {required this.words, super.key});

  static const width = 104.0;
  static const space = 12.0;

  final Widget picture;

  /// Below each other.
  final List<Widget> words;

  @override
  Widget build(BuildContext context) {
    final small = SizedBox(width: width, child: picture);
    final below = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: words,
    );
    if (MediaQuery.textScalerOf(context).scale(1) > 1.5) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: space,
        children: [small, below],
      );
    }
    return Row(
      spacing: space,
      children: [
        small,
        Expanded(child: below),
      ],
    );
  }
}
