import 'package:material_ui/material_ui.dart';

import '../core/course_dates.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../core/parts/heading.dart';
import '../core/parts/notice_row.dart';
import '../core/parts/wait.dart';
import '../core/progress.dart';
import '../core/progress_bar.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'content_list.dart';
import 'contents.dart';
import 'course_home.dart';
import 'course_tab.dart';
import 'results.dart';

/// How much of the course the learner has completed, and what comes next.
class CompletionCard extends StatelessWidget {
  const CompletionCard(
    this.home, {
    required this.isWaiting,
    required this.onOpen,
    required this.onOpenList,
    super.key,
  });

  final CourseHome home;

  /// Whether the number that the website has is still to come.
  final bool isWaiting;
  final ValueChanged<Place> onOpen;
  final ValueChanged<ContentList> onOpenList;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return _HomeCard(
      title: texts.courseCourseContainerProgressTitle,
      link: texts.courseCourseCarouselAllContent,
      onLink: () => onOpenList(ContentList.all),
      children: [
        if (isWaiting)
          const _ResultsOutline()
        else if (home.unitsDone case final done?) ...[
          ProgressBar(done),
          Text(texts.courseCourseCarouselProgressCompletion(done.percent)),
        ] else
          Text(texts.courseErrorCoursewareUnavailable),
        if (home.nextUnit case final next?)
          _NextRow(
            icon: AppIcon.subsection,
            name: next.subsection.name,
            note: next.section.name,
            onTap: () => onOpen(next),
          ),
      ],
    );
  }
}

/// How many videos the learner watched, and which one is next.
class VideosCard extends StatelessWidget {
  const VideosCard(
    this.contents, {
    required this.onOpen,
    required this.onOpenList,
    super.key,
  });

  final Contents contents;
  final ValueChanged<Place> onOpen;
  final ValueChanged<ContentList> onOpenList;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final title = texts.courseCourseContentVideos;
    final done = contents.videosDone;
    if (done == null) {
      return _HomeCard(
        title: title,
        children: [Text(texts.courseErrorVideosUnavailable)],
      );
    }
    return _HomeCard(
      title: title,
      link: texts.courseCourseCarouselViewAllVideos,
      onLink: () => onOpenList(ContentList.videos),
      children: [
        ProgressBar(done),
        Text(
          texts.courseCourseProgressCompleted(done.done, done.total),
          semanticsLabel: texts.courseAccessibilityVideoProgressSection(
            done.done,
            done.total,
          ),
        ),
        if (contents.nextVideo case final next?) ...[
          _Label(texts.courseCourseCarouselNextVideo),
          _NextRow(
            icon: AppIcon.video,
            name: next.name,
            note: next.place.subsection.name,
            onTap: () => onOpen(next.place),
          ),
        ] else if (done.isAll)
          Text(texts.courseCourseCarouselAllVideosCompleted),
      ],
    );
  }
}

/// How many assignments the learner completed, and which one is due next.
class AssignmentsCard extends StatelessWidget {
  const AssignmentsCard(
    this.contents, {
    required this.hasEnded,
    required this.onOpen,
    required this.onOpenList,
    super.key,
  });

  final Contents contents;

  /// Whether the course is over. No assignment is next then.
  final bool hasEnded;
  final ValueChanged<Place> onOpen;
  final ValueChanged<ContentList> onOpenList;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final title = texts.courseCourseContentAssignments;
    final done = contents.assignmentsDone;
    if (done == null) {
      return _HomeCard(
        title: title,
        children: [Text(texts.courseErrorAssignmentsUnavailable)],
      );
    }
    return _HomeCard(
      title: title,
      link: texts.courseCourseCarouselViewAllAssignments,
      onLink: () => onOpenList(ContentList.assignments),
      children: [
        ProgressBar(done),
        Text(
          texts.courseAccessibilityCarouselAssignmentsCompleted(
            done.done,
            done.total,
          ),
        ),
        if (done.isAll)
          Text(texts.courseCourseCarouselAllAssignmentsCompleted)
        // None may be next though some aren't done: the rest can be locked.
        else if (contents.nextAssignment case final next? when !hasEnded)
          ..._next(context, next),
      ],
    );
  }

  List<Widget> _next(BuildContext context, Place next) {
    final texts = Texts.of(context);
    final now = DateTime.now();
    final due = next.subsection.due;
    final isLate = due?.isBefore(now) ?? false;
    return [
      _Label(
        isLate
            ? texts.courseCourseDatesPastDue
            : texts.courseCourseCarouselNextAssignments,
      ),
      _NextRow(
        icon: isLate ? AppIcon.late : AppIcon.assignment,
        urgent: isLate,
        name: next.subsection.name,
        note: switch (due) {
          null => next.section.name,
          _ when isLate => dayInWords(context, due),
          _ => dueInWords(context, due, now),
        },
        onTap: () => onOpen(next),
      ),
    ];
  }
}

/// What the learner's grade is, and what it needs to be.
class GradesCard extends StatelessWidget {
  const GradesCard(
    this.home, {
    required this.isWaiting,
    required this.onOpenTab,
    super.key,
  });

  final CourseHome home;

  /// Whether the grades are still to come.
  final bool isWaiting;
  final ValueChanged<CourseTab> onOpenTab;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final title = texts.courseCourseCarouselGrades;
    final grades = home.results?.grades;
    if (grades == null) {
      return _HomeCard(
        title: title,
        children: [
          if (isWaiting)
            const _ResultsOutline()
          else
            Text(texts.courseCourseHomeGradesUnavailable),
        ],
      );
    }
    final Grades(:percent, :neededPercent, :kinds) = grades;
    // The grades say nothing of assignments that open later.
    if (kinds.isEmpty && home.contents.assignmentsDone == null) {
      return _HomeCard(
        title: title,
        children: [
          Text(texts.courseCourseContainerProgressNoGradedAssignments),
        ],
      );
    }
    return _HomeCard(
      title: title,
      link: texts.courseCourseContainerProgress,
      onLink: () => onOpenTab(CourseTab.progress),
      children: [
        Text(texts.courseCourseCarouselGradesDescription),
        _Label(
          '${texts.courseCourseContainerProgressCurrentOverallWeightedGrade} '
          '$percent%',
        ),
        _GradeBar(percent: percent, needed: neededPercent),
        if (neededPercent != null)
          Text(
            texts.courseCourseContainerProgressWeightedGradeRequired(
              neededPercent,
            ),
          ),
        for (final kind in kinds.keys)
          if (home.handedIn(kind) case final done?) _Kind(kind, done),
      ],
    );
  }
}

/// The look of each card: a [title], what it says, and a link to more.
class _HomeCard extends StatelessWidget {
  const _HomeCard({
    required this.title,
    required this.children,
    this.link,
    this.onLink,
  });

  final String title;
  final List<Widget> children;
  final String? link;
  final VoidCallback? onLink;

  @override
  Widget build(BuildContext context) => Card(
    // Or a screen reader says all of it at once.
    semanticContainer: false,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        // The link is at the bottom, however high the card is.
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        spacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Heading.ofPart(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ...children,
            ],
          ),
          if (link case final link?)
            LinkButton(onPressed: onLink, child: Text(link)),
        ],
      ),
    ),
  );
}

/// Where a bar and the words about it will be.
class _ResultsOutline extends StatelessWidget {
  const _ResultsOutline();

  @override
  Widget build(BuildContext context) => const Outline(
    child: Column(
      spacing: 16,
      children: [
        OutlineBlock(width: 1, height: 6),
        OutlineBlock(width: 0.8, height: 14),
      ],
    ),
  );
}

/// Says what the row below it is.
class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.titleSmall);
}

/// Says what is next, and leads there.
class _NextRow extends StatelessWidget {
  const _NextRow({
    required this.icon,
    required this.name,
    required this.note,
    required this.onTap,
    this.urgent = false,
  });

  final AppIcon icon;
  final String name;
  final String note;
  final bool urgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return NoticeRow(
      icon: icon,
      urgent: urgent,
      title: Text(
        name,
        style: textTheme.titleSmall!.forNames.copyWith(
          color: urgent ? colors.onErrorContainer : null,
        ),
      ),
      // Often a name too.
      note: Text(note, style: const TextStyle().forNames),
      onTap: onTap,
    );
  }
}

/// The grade, with a mark where the learner passes. The words beside it say the
/// same.
class _GradeBar extends StatelessWidget {
  const _GradeBar({required this.percent, required this.needed});

  final int percent;
  final int? needed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 20,
    child: Stack(
      alignment: Alignment.center,
      children: [
        ProgressBar(Progress(done: percent, total: 100)),
        if (needed case final needed?)
          Align(
            alignment: AlignmentDirectional(needed / 50 - 1, 0),
            child: Container(
              width: 3,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.onSurface,
                borderRadius: const BorderRadius.all(Radius.circular(2)),
              ),
            ),
          ),
      ],
    ),
  );
}

/// How many assignments of one kind the learner completed.
class _Kind extends StatelessWidget {
  const _Kind(this.name, this.progress);

  final String name;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final Progress(:done, :total) = progress;
    return MergeSemantics(
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(name, style: Theme.of(context).textTheme.titleSmall!.forNames),
          Text(
            texts.courseCourseProgressCompleted(done, total),
            semanticsLabel: texts
                .courseAccessibilityCarouselAssignmentsCompleted(done, total),
          ),
        ],
      ),
    );
  }
}
