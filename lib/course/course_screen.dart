import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/heading.dart';
import '../core/parts/next_page.dart';
import '../core/parts/page_body.dart';
import '../core/pictures/course_picture.dart';
import '../l10n/texts.dart';

/// Placeholder until course home is built in part 3 of step 2 of the plan.
class CourseScreen extends StatelessWidget {
  const CourseScreen(this.course, {super.key});

  static Route<void> route(Course course) =>
      MaterialPageRoute(builder: (_) => CourseScreen(course));

  final Course course;

  @override
  Widget build(BuildContext context) => NextPage(
    from: Texts.of(context).dashboardLearnTitle,
    slivers: (sides) => [
      PagePart(
        sides: sides,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 24,
          children: [
            Card(child: CoursePicture.whole(course)),
            Heading(
              child: Text(
                course.name,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
