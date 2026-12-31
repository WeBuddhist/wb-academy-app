import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/course.dart';
import '../core/course_dates.dart';
import '../core/go_on_button.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/keyboard_press.dart';
import '../core/parts/notice_row.dart';
import '../core/parts/wait.dart';
import '../core/pictures/course_picture.dart';
import '../core/progress.dart';
import '../core/progress_bar.dart';
import '../core/theme.dart';
import '../core/why_locked.dart';
import '../l10n/texts.dart';
import 'my_courses.dart';

/// The course the learner is busy with: how far they are, what is due, and a
/// button to go on.
class CurrentCourseCard extends StatelessWidget {
  const CurrentCourseCard(
    this.current, {
    required this.onOpen,
    required this.onGoOn,
    super.key,
  });

  final CurrentCourse current;

  /// Opens the page of the course.
  final VoidCallback onOpen;

  /// The same, and goes on where the learner was.
  final VoidCallback onGoOn;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final now = DateTime.now();
    return GivesWay(
      builder: (onPress) => _Layout(
        picture: CoursePicture.whole(current.course),
        name: _Name(current.course),
        progress: switch (current.progress) {
          final progress? => _Progress(progress),
          null => null,
        },
        whatToDo: [
          if (current.lateAt(now) case final late when late.isNotEmpty)
            _Due(
              icon: AppIcon.late,
              late: true,
              name: late.length == 1 ? late.single.name : null,
              due: texts.dashboardPastDueAssignmentsCount(late.length),
              onTap: onOpen,
            ),
          if (current.nextAt(now) case final next when next.isNotEmpty)
            _Due(
              icon: AppIcon.assignment,
              name: next.length == 1 ? next.single.name : null,
              due: next.length == 1
                  ? dueInWords(context, next.single.due, now)
                  : texts.dashboardLearnPrimaryCardFutureAssignments(
                      next.length,
                      dayInWords(context, next.first.due),
                    ),
              onTap: onOpen,
            ),
        ],
        goOn: switch (current.course.lockAt(now)) {
          final lock? => WhyLocked(lock),
          null => GoOnButton(
            started: current.started,
            unit: current.lastUnit,
            onPressed: onGoOn,
          ),
        },
        onTap: onOpen,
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
            children: const [
              OutlineBlock(width: 0.8, height: 26),
              OutlineBlock(width: 0.45, height: 14),
            ],
          ),
        ),
        progress: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: const [
              OutlineBlock(width: 1, height: 6),
              OutlineBlock(width: 0.6, height: 14),
            ],
          ),
        ),
        whatToDo: const [OutlineBlock(width: 1, height: 56)],
        goOn: const OutlineBlock(width: 1, height: 64),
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
    final dates = courseDates(context, course);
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
  const _Progress(this.progress);

  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final Progress(:done, :total) = progress;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          ProgressBar(progress),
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
              ExcludeSemantics(
                child: Text(
                  '${progress.percent}%',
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
