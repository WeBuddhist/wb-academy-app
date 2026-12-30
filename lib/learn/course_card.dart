import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/course.dart';
import '../core/motion.dart';
import '../core/parts/keyboard_press.dart';
import '../core/pictures/course_picture.dart';
import '../core/theme.dart';
import '../course/course_screen.dart';

/// A course among others: its picture and its name.
class CourseCard extends StatelessWidget {
  const CourseCard(this.course, {super.key});

  final Course course;

  @override
  Widget build(BuildContext context) {
    void open() => Navigator.of(context).push(CourseScreen.route(course));
    return GivesWay(
      builder: (onPress) => Card(
        child: Semantics(
          button: true,
          child: KeyboardPress(
            onPress: open,
            shape: const RoundedRectangleBorder(
              borderRadius: Brand.cardCorners,
            ),
            child: InkWell(
              onTap: open,
              onHighlightChanged: onPress,
              canRequestFocus: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CoursePicture(course),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      course.name,
                      style: Theme.of(context).textTheme.titleSmall!.forNames,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
