import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/pictures/picture_store.dart';
import '../core/pictures/server_picture.dart';
import 'my_courses.dart';

/// The picture of [course], or a faint logo until there is one.
class CoursePicture extends StatelessWidget {
  const CoursePicture(this.course, {super.key});

  final Course course;

  @override
  Widget build(BuildContext context) {
    final standIn = ColoredBox(
      color: Theme.of(context).colorScheme.surfaceDim,
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Opacity(
          opacity: 0.4,
          child: Image(
            image: AssetImage('assets/images/logo.png'),
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: switch (course.picture) {
        null => standIn,
        final address => Image(
          image: ServerPicture(address, context.read<PictureStore>()),
          fit: BoxFit.cover,
          excludeFromSemantics: true,
          frameBuilder: (_, picture, frame, _) =>
              frame == null ? standIn : picture,
          errorBuilder: (_, _, _) => standIn,
        ),
      },
    );
  }
}
