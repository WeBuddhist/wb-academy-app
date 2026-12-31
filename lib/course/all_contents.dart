import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/go_on_button.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/row_group.dart';
import '../core/progress_bar.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'content_groups.dart';
import 'content_row.dart';
import 'contents.dart';
import 'course_home.dart';
import 'subsection_screen.dart';

/// Every section of a course, with its subsections below it while it is open.
class AllContents extends StatelessWidget {
  const AllContents(
    this.course,
    this.home, {
    required this.openOrClosed,
    required this.onOpen,
    required this.showsCompleted,
    required this.onShowCompleted,
    required this.sides,
    super.key,
  });

  final Course course;
  final CourseHome home;

  /// The sections that the learner opened or closed, by id, and whether each is
  /// open now. The others are open until they are completed.
  final Map<String, bool> openOrClosed;
  final void Function(Section section, {required bool isOpen}) onOpen;
  final bool showsCompleted;
  final ValueChanged<bool> onShowCompleted;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final CourseHome(:contents, :goOn) = home;
    if (contents.sections.isEmpty) {
      return NothingListed(
        texts.courseErrorCoursewareUnavailable,
        sides: sides,
      );
    }
    return ContentGroups(
      done: home.sectionsDone,
      doneInWords: (done) => Text(
        texts.courseCourseProgressSectionsCompleted(done.done, done.total),
        semanticsLabel: texts.courseAccessibilitySectionsCompleted(
          done.done,
          done.total,
        ),
      ),
      next: goOn == null
          ? null
          : GoOnButton(
              started: home.hasBegun,
              unit: goOn.unit.name,
              onPressed: () =>
                  openUnit(context, goOn, course: course, from: course.name),
            ),
      groups: [
        for (final section in contents.sections)
          (
            id: section.id,
            isDone: home.isSectionDone(section),
            child: _section(context, section),
          ),
      ],
      showsCompleted: showsCompleted,
      onShowCompleted: onShowCompleted,
      sides: sides,
    );
  }

  Widget _section(BuildContext context, Section section) {
    final texts = Texts.of(context);
    final done = home.doneIn(section);
    final isDone = home.isSectionDone(section);
    final isOpen = openOrClosed[section.id] ?? !isDone;
    return AnimatedSize(
      duration: motion(context, gentle),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: RowGroup(
        edge: done == null ? null : ProgressBar.onEdge(done),
        rows: [
          GroupRow(
            icon: isDone ? AppIcon.done : null,
            title: Text(
              section.name,
              style: const TextStyle(fontWeight: FontWeight.w600).forNames,
            ),
            meaning: switch (done) {
              null => null,
              _ when isDone => texts.courseCourseContainerProgressCompleted,
              _ => texts.courseAccessibilityAssignmentCompletion(
                done.done,
                done.total,
              ),
            },
            isOpen: isOpen,
            onTap: () async => onOpen(section, isOpen: !isOpen),
          ),
          if (isOpen)
            for (final subsection in section.subsections)
              subsectionRow(
                context,
                subsection,
                about: subsection.assignmentKind,
                isDone: home.isSubsectionDone(subsection),
                hasEnded: course.hasEndedAt(DateTime.now()),
                onTap: () => openSubsection(
                  context,
                  subsection.id,
                  course: course,
                  from: course.name,
                ),
              ),
        ],
      ),
    );
  }
}
