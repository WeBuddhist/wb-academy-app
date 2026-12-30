import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/course_dates.dart';
import '../core/parts/heading.dart';
import '../core/parts/next_page.dart';
import '../core/parts/page_body.dart';
import '../core/pictures/course_picture.dart';
import '../core/why_locked.dart';

/// Placeholder until course home is built in part 3 of step 2 of the plan. It
/// already says why a course can't be opened.
class CourseScreen extends StatelessWidget {
  const CourseScreen(this.course, {required this.from, super.key});

  static Route<void> route(Course course, {required String from}) =>
      MaterialPageRoute(builder: (_) => CourseScreen(course, from: from));

  final Course course;

  /// The name of the page before.
  final String from;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return NextPage(
      from: from,
      slivers: (sides) => [
        PagePart(
          sides: sides,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(child: CoursePicture.whole(course)),
              const SizedBox(height: 24),
              Heading(
                child: Text(course.name, style: textTheme.headlineMedium),
              ),
              if (courseDates(context, course) case final dates?) ...[
                const SizedBox(height: 8),
                Text(
                  dates,
                  style: textTheme.bodyMedium!.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              if (course.lockAt(DateTime.now()) case final lock?) ...[
                const SizedBox(height: 24),
                WhyLocked(lock),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
