import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../logo.dart';
import '../motion.dart';
import 'picture_store.dart';
import 'server_picture.dart';

/// The picture at an address, or a faint logo until it is there.
class PictureOrLogo extends StatelessWidget {
  /// Cut to the [shape] that all pictures in a row have.
  const PictureOrLogo(this.address, {super.key}) : _isWhole = false;

  /// In its own shape.
  const PictureOrLogo.whole(this.address, {super.key}) : _isWhole = true;

  static const shape = 16 / 9;

  /// Null if there is none.
  final Uri? address;
  final bool _isWhole;

  @override
  Widget build(BuildContext context) {
    final standIn = AspectRatio(
      aspectRatio: shape,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceDim,
        child: const FractionallySizedBox(
          widthFactor: 0.8,
          heightFactor: 0.8,
          child: Logo.faint(0.4),
        ),
      ),
    );
    final picture = switch (address) {
      null => standIn,
      final address => Image(
        image: ServerPicture(address, context.read<PictureStore>()),
        width: double.infinity,
        height: _isWhole ? null : double.infinity,
        fit: _isWhole ? BoxFit.contain : BoxFit.cover,
        excludeFromSemantics: true,
        frameBuilder: (context, picture, frame, atOnce) => atOnce
            ? picture
            : AnimatedSwitcher(
                duration: motion(context, gentle),
                child: frame == null ? standIn : picture,
              ),
        errorBuilder: (_, _, _) => standIn,
      ),
    };
    return _isWhole ? picture : AspectRatio(aspectRatio: shape, child: picture);
  }
}
