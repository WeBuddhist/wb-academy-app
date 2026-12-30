import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../course.dart';
import '../logo.dart';
import '../motion.dart';
import 'picture_store.dart';
import 'server_picture.dart';

/// The picture of [course], or a faint logo until there is one.
class CoursePicture extends StatelessWidget {
  /// Cut to the shape that all pictures in a row have.
  const CoursePicture(this.course, {super.key}) : _whole = false;

  /// In its own shape, because staff put text in pictures. A high one leaves
  /// space on both sides.
  const CoursePicture.whole(this.course, {super.key}) : _whole = true;

  static const _highest = 260.0;

  final Course course;
  final bool _whole;

  @override
  Widget build(BuildContext context) {
    const shape = 16 / 9;
    final standIn = AspectRatio(
      aspectRatio: shape,
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceDim,
        child: const Padding(
          padding: EdgeInsets.all(16),
          child: Logo.faint(0.4),
        ),
      ),
    );
    final picture = switch (course.picture) {
      null => standIn,
      final address => Image(
        // One that is still missing gets another chance after each answer.
        key: ObjectKey(course),
        image: ServerPicture(address, context.read<PictureStore>()),
        width: double.infinity,
        height: _whole ? null : double.infinity,
        fit: _whole ? BoxFit.contain : BoxFit.cover,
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
    return _whole
        ? ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _highest),
            child: picture,
          )
        : AspectRatio(aspectRatio: shape, child: picture);
  }
}
