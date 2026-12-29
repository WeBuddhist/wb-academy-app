import 'package:material_ui/material_ui.dart';

import '../learn/course_picture.dart';
import '../learn/my_courses.dart';

/// Placeholder until course home is built in part 3 of step 2 of the plan.
class CourseScreen extends StatelessWidget {
  const CourseScreen(this.course, {super.key});

  static Route<void> route(Course course) =>
      MaterialPageRoute(builder: (_) => CourseScreen(course));

  final Course course;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 24,
              children: [
                Card(child: CoursePicture.whole(course)),
                Text(
                  course.name,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
