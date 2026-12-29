import 'package:flutter/widgets.dart';

/// A title that someone with a screen reader can jump to.
class Heading extends StatelessWidget {
  /// What a page is called.
  const Heading({required this.child, super.key}) : _level = 1;

  /// What a part of a page is called.
  const Heading.ofPart({required this.child, super.key}) : _level = 2;

  final Widget child;

  /// The phones go by this one. For them, `header` alone isn't a heading.
  final int _level;

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, headingLevel: _level, child: child);
}
