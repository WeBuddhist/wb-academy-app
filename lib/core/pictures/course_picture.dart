import 'package:material_ui/material_ui.dart';

import '../course.dart';
import 'picture_or_logo.dart';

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
    // One that is still missing gets another chance after each answer.
    final key = ObjectKey(course);
    return _whole
        ? ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: _highest),
            child: PictureOrLogo.whole(course.picture, key: key),
          )
        : PictureOrLogo(course.picture, key: key);
  }
}
