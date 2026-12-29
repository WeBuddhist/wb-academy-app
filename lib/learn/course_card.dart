import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../course/course_screen.dart';
import 'course_picture.dart';
import 'my_courses.dart';

/// A course among others: its picture and its name.
class CourseCard extends StatelessWidget {
  const CourseCard(this.course, {super.key});

  final Course course;

  @override
  Widget build(BuildContext context) => Card(
    child: InkWell(
      onTap: () => Navigator.of(context).push(CourseScreen.route(course)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CoursePicture(course),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(
              course.name,
              style: Theme.of(context).textTheme.bodyMedium!.forNames,
            ),
          ),
        ],
      ),
    ),
  );
}
