import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/course.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../core/parts/keyboard_press.dart';
import '../core/parts/notice_row.dart';
import '../core/parts/wait.dart';
import '../core/pictures/course_picture.dart';
import '../core/theme.dart';
import '../course/course_screen.dart';
import '../l10n/texts.dart';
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
    return GivesWay(
      builder: (onPress) => _Layout(
        picture: CoursePicture.whole(current.course),
        name: _Name(current.course),
        progress: current.total > 0 ? _Progress(current) : null,
        whatToDo: [
          if (current.lateAt(now) case final late when late.isNotEmpty)
            _Due(
              icon: AppIcon.late,
              late: true,
              name: late.length == 1 ? late.single.name : null,
              due: texts.dashboardPastDueAssignmentsCount(late.length),
              onTap: open,
            ),
          if (current.nextAt(now) case final next when next.isNotEmpty)
            _Due(
              icon: AppIcon.assignment,
              name: next.length == 1 ? next.single.name : null,
              due: next.length == 1
                  ? _when(context, next.single.due, now)
                  : texts.dashboardLearnPrimaryCardFutureAssignments(
                      next.length,
                      _day(context, next.first.due),
                    ),
              onTap: open,
            ),
        ],
        goOn: _GoOn(current, onPressed: open),
        onTap: open,
        onPress: onPress,
      ),
    );
  }
}

/// Where the card of the current course will be, while the app waits for it.
class CurrentCourseOutline extends StatelessWidget {
  const CurrentCourseOutline({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceDim;
    Widget line(double width, double height) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: width,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.all(Radius.circular(6)),
        ),
      ),
    );
    return Outline(
      child: _Layout(
        picture: AspectRatio(
          aspectRatio: 16 / 9,
          child: ColoredBox(color: color),
        ),
        name: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [line(0.8, 26), line(0.45, 14)],
          ),
        ),
        progress: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [line(1, 6), line(0.6, 14)],
          ),
        ),
        whatToDo: [line(1, 56)],
        goOn: line(1, 64),
      ),
    );
  }
}

/// Where everything is on the card. On a tablet, or a phone held sideways, the
/// picture is beside the text.
class _Layout extends StatelessWidget {
  const _Layout({
    required this.picture,
    required this.name,
    required this.progress,
    required this.whatToDo,
    required this.goOn,
    this.onTap,
    this.onPress,
  });

  final Widget picture;
  final Widget name;
  final Widget? progress;
  final List<Widget> whatToDo;
  final Widget goOn;

  /// For the part that is about the course itself.
  final VoidCallback? onTap;
  final ValueChanged<bool>? onPress;

  Widget get _whatToDo => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ...whatToDo,
        if (whatToDo.isNotEmpty) const SizedBox.shrink(),
        goOn,
      ],
    ),
  );

  /// Two of these lead to the same course. Someone who can't see or touch the
  /// screen then only needs the one with [name].
  Widget _about(List<Widget> children) {
    final onTap = this.onTap;
    final isNamed = children.contains(name);
    final about = InkWell(
      onTap: onTap,
      onHighlightChanged: onPress,
      excludeFromSemantics: !isNamed,
      canRequestFocus: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    if (!isNamed || onTap == null) return about;
    return Semantics(
      button: true,
      child: KeyboardPress(
        onPress: onTap,
        shape: const RoundedRectangleBorder(borderRadius: Brand.cardCorners),
        child: about,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) => Card(
      child: space.maxWidth >= MediaQuery.textScalerOf(context).scale(520)
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _about([
                    picture,
                    if (progress != null) ...[
                      const SizedBox(height: 16),
                      ?progress,
                    ],
                  ]),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _about([name]),
                      _whatToDo,
                    ],
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _about([picture, name, ?progress]),
                _whatToDo,
              ],
            ),
    ),
  );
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
        spacing: 8,
        children: [
          // The text below says the same.
          ExcludeSemantics(
            // Moves when the learner has done more.
            child: TweenAnimationBuilder(
              tween: Tween(end: done / total),
              duration: motion(context, const Duration(milliseconds: 600)),
              curve: Curves.easeOutCubic,
              builder: (_, done, _) => LinearProgressIndicator(value: done),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  Texts.of(context)
                      .courseAccessibilityCarouselAssignmentsCompleted(
                        done,
                        total,
                      ),
                ),
              ),
              // Rounded down: 100% only when all are done.
              ExcludeSemantics(
                child: Text(
                  '${done * 100 ~/ total}%',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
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
    return MainButton(
      onPressed: onPressed,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 6,
              children: [
                Icon(AppIcon.goOn.of(context), size: 22),
                Flexible(
                  child: Text(
                    current.started
                        ? texts.dashboardLearnPrimaryCardResume
                        : texts.dashboardLearnPrimaryCardStartCourse,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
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
    this.late = false,
  });

  final AppIcon icon;

  /// Whether the time for it is over, which must not be missed.
  final bool late;
  final String? name;
  final String due;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final title = theme.textTheme.titleSmall!.copyWith(
      color: late ? colors.onErrorContainer : null,
    );
    return NoticeRow(
      icon: icon,
      urgent: late,
      title: switch (name) {
        final name? => Text(name, style: title.forNames),
        null => Text(due, style: title),
      },
      note: name == null ? null : Text(due),
      onTap: onTap,
    );
  }
}

/// When [course] ends or, if it has no end or is still to begin, when it starts.
/// Null if nobody has said.
String? _dates(BuildContext context, Course course) {
  final texts = Texts.of(context);
  final now = DateTime.now();
  final Course(:starts, :startsInWords, :ends) = course;
  final isToBegin = starts != null && starts.isAfter(now);
  if (ends != null && !isToBegin) {
    final label = ends.isAfter(now)
        ? texts.coreDateCourseEnds
        : texts.coreDateCourseEnded;
    return '$label ${_day(context, ends)}';
  }
  if (starts == null) return null;
  return '${texts.coreDateCourseStarts} '
      '${startsInWords ?? _day(context, starts)}';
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
