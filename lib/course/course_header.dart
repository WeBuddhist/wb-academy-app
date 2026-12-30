import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/course_dates.dart';
import '../core/parts/heading.dart';
import '../core/pictures/course_picture.dart';

/// The picture, name and dates of [course], at the top of its page.
class CourseHeader extends StatelessWidget {
  const CourseHeader(this.course, {this.nameKey, super.key});

  final Course course;

  /// For the page to find out where the name is.
  final GlobalKey? nameKey;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(child: CoursePicture.whole(course)),
        const SizedBox(height: 16),
        Heading(
          key: nameKey,
          child: Text(course.name, style: textTheme.headlineMedium),
        ),
        if (courseDates(context, course) case final dates?) ...[
          const SizedBox(height: 4),
          Text(
            dates,
            style: textTheme.bodyMedium!.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}
