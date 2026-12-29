import 'package:material_ui/material_ui.dart';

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
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Text(
            course.name,
            style: Theme.of(context).textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    ),
  );
}
