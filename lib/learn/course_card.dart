import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/course.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/keyboard_press.dart';
import '../core/pictures/course_picture.dart';
import '../core/progress.dart';
import '../core/progress_bar.dart';
import '../core/theme.dart';
import '../course/course_screen.dart';
import '../l10n/texts.dart';

/// A course among others: its picture and its name, with a lock if the learner
/// can't open it.
class CourseCard extends StatelessWidget {
  const CourseCard(
    this.course, {
    required this.from,
    this.dates,
    this.progress,
    super.key,
  });

  final Course course;

  /// The name of the page that the card is on.
  final String from;

  /// When the course starts or ends, if the card should say so.
  final String? dates;
  final Progress? progress;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    final locked = course.lockAt(DateTime.now()) != null;
    void open() =>
        Navigator.of(context).push(CourseScreen.route(course, from: from));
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
                  Stack(
                    children: [
                      CoursePicture(course),
                      // On top, so that nothing moves when the app finds out.
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: AnimatedSwitcher(
                          duration: motion(context, gentle),
                          child: switch (progress) {
                            final progress? => ProgressBar.onEdge(progress),
                            null => const SizedBox.shrink(),
                          },
                        ),
                      ),
                      if (locked)
                        const PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: _LockMark(),
                        ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 4,
                      children: [
                        Text(
                          course.name,
                          style: textTheme.titleSmall!.forNames,
                        ),
                        if (dates case final dates?)
                          Text(
                            dates,
                            style: textTheme.bodySmall!.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  // What the picture shows, for a screen reader.
                  if (progress case final progress?)
                    Semantics(
                      label: texts
                          .courseAccessibilityCarouselAssignmentsCompleted(
                            progress.done,
                            progress.total,
                          ),
                    ),
                  if (locked)
                    Semantics(label: texts.courseCourseContainerProgressLocked),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shows on a picture that the course can't be opened.
class _LockMark extends StatelessWidget {
  const _LockMark();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        shape: BoxShape.circle,
        border: Border.all(color: colors.outlineVariant),
      ),
      child: SizedBox.square(
        dimension: 32,
        child: Icon(
          AppIcon.locked.of(context),
          size: 18,
          color: colors.onSurface,
        ),
      ),
    );
  }
}
