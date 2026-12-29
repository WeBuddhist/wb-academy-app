import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../course/course_screen.dart';
import '../l10n/texts.dart';
import 'course_picture.dart';
import 'my_courses.dart';

/// The course the learner is busy with: how far they are, what is due, and a
/// button to go on.
class CurrentCourseCard extends StatelessWidget {
  const CurrentCourseCard(this.current, {super.key});

  final CurrentCourse current;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final now = DateTime.now();
    void open() =>
        Navigator.of(context).push(CourseScreen.route(current.course));
    final name = _Name(current.course);
    final progress = current.total > 0 ? _Progress(current) : null;
    final whatToDo = [
      if (current.lateAt(now) case final late when late.isNotEmpty)
        _Due(
          icon: Icons.warning_amber,
          name: late.length == 1 ? late.single.name : null,
          due: texts.dashboardPastDueAssignmentsCount(late.length),
          onTap: open,
        ),
      if (current.nextAt(now) case final next when next.isNotEmpty)
        _Due(
          icon: Icons.assignment_outlined,
          name: next.length == 1 ? next.single.name : null,
          due: next.length == 1
              ? _when(context, next.single.due, now)
              : texts.dashboardLearnPrimaryCardFutureAssignments(
                  next.length,
                  _day(context, next.first.due),
                ),
          onTap: open,
        ),
      Padding(
        padding: const EdgeInsets.all(16),
        child: _GoOn(current, onPressed: open),
      ),
    ];
    return LayoutBuilder(
      builder: (context, space) => Card(
        // As on a tablet, or a phone held sideways.
        child: space.maxWidth >= MediaQuery.textScalerOf(context).scale(520)
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: open,
                      child: Column(
                        children: [
                          CoursePicture.whole(current.course),
                          if (progress != null) ...[
                            const SizedBox(height: 16),
                            progress,
                          ],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InkWell(onTap: open, child: name),
                        ...whatToDo,
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InkWell(
                    onTap: open,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        CoursePicture.whole(current.course),
                        name,
                        ?progress,
                      ],
                    ),
                  ),
                  ...whatToDo,
                ],
              ),
      ),
    );
  }
}

/// The name and dates of [course].
class _Name extends StatelessWidget {
  const _Name(this.course);

  final Course course;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dates = _dates(context, course);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          Text(course.name, style: theme.textTheme.titleLarge),
          if (dates != null)
            Text(
              dates,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }
}

/// How many of the assignments are done.
class _Progress extends StatelessWidget {
  const _Progress(this.current);

  final CurrentCourse current;

  @override
  Widget build(BuildContext context) {
    final CurrentCourse(:done, :total) = current;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          // The text below says the same.
          ExcludeSemantics(child: LinearProgressIndicator(value: done / total)),
          Text(
            Texts.of(context)
                .courseAccessibilityCarouselAssignmentsCompleted(done, total),
          ),
        ],
      ),
    );
  }
}

/// The button to start the course, or to go on where the learner was.
class _GoOn extends StatelessWidget {
  const _GoOn(this.current, {required this.onPressed});

  final CurrentCourse current;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final theme = Theme.of(context);
    return FilledButton(
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Text(
              current.started
                  ? texts.dashboardLearnPrimaryCardResume
                  : texts.dashboardLearnPrimaryCardStartCourse,
              textAlign: TextAlign.center,
            ),
            if (current.lastUnit case final unit?)
              Text(
                unit,
                style: theme.textTheme.bodyMedium!.forNames.copyWith(
                  color: theme.colorScheme.onPrimary,
                ),
                textAlign: TextAlign.center,
              ),
          ],
        ),
      ),
    );
  }
}

/// One assignment by its [name], or several together.
class _Due extends StatelessWidget {
  const _Due({
    required this.icon,
    required this.name,
    required this.due,
    required this.onTap,
  });

  final IconData icon;
  final String? name;
  final String due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Divider(height: 1),
      ListTile(
        leading: Icon(icon),
        title: switch (name) {
          final name? => Text(
            name,
            style: Theme.of(context).textTheme.bodyLarge!.forNames,
          ),
          null => Text(due),
        },
        subtitle: name == null ? null : Text(due),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    ],
  );
}

/// When [course] ends or, if it has no end, when it starts. Null if nobody has
/// said either.
String? _dates(BuildContext context, Course course) {
  final texts = Texts.of(context);
  if (course.ends case final ends?) {
    final label = ends.isAfter(DateTime.now())
        ? texts.coreDateCourseEnds
        : texts.coreDateCourseEnded;
    return '$label ${_day(context, ends)}';
  }
  if (course.starts case final starts?) {
    return '${texts.coreDateCourseStarts} ${_day(context, starts)}';
  }
  return null;
}

/// How long there is from [now] until [due], in days as on a calendar.
String _when(BuildContext context, DateTime due, DateTime now) {
  final texts = Texts.of(context);
  // Days in UTC all have 24 hours.
  final days = DateTime.utc(
    due.year,
    due.month,
    due.day,
  ).difference(DateTime.utc(now.year, now.month, now.day)).inDays;
  return switch (days) {
    0 => texts.courseCourseDueToday,
    1 => texts.courseCourseDueTomorrow,
    _ => texts.coreDateDueInLeft(days, _day(context, due)),
  };
}

String _day(BuildContext context, DateTime date) =>
    DateFormat.yMMMd(Localizations.localeOf(context).toString()).format(date);
