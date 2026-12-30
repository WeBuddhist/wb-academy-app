import 'package:flutter/widgets.dart';

/// The app's logo. It says nothing that the text beside it doesn't, so a screen
/// reader leaves it out.
class Logo extends StatelessWidget {
  const Logo({this.height, super.key}) : _opacity = 1;

  /// In the background, or in place of a picture.
  const Logo.faint(this._opacity, {super.key}) : height = null;

  /// As large as there is space for, if none is given.
  final double? height;
  final double _opacity;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: _opacity,
    child: Image(
      image: const AssetImage('assets/images/logo.png'),
      height: height,
      excludeFromSemantics: true,
    ),
  );
}
