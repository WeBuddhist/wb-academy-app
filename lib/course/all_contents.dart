import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/go_on_button.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/row_group.dart';
import '../core/progress_bar.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'content_cubit.dart';
import 'content_groups.dart';
import 'contents.dart';
import 'course_standing.dart';
import 'subsection_row.dart';
import 'subsection_screen.dart';

/// Every section of a course, with its subsections below it while it is open.
class AllContents extends StatelessWidget {
  const AllContents(
    this.course,
    this.standing, {
    required this.sides,
    super.key,
  });

  final Course course;
  final CourseStanding standing;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final CourseStanding(:contents, :goOn) = standing;
    if (contents.sections.isEmpty) {
      return NothingListed(
        texts.courseErrorCoursewareUnavailable,
        sides: sides,
      );
    }
    return ContentGroups(
      done: standing.sectionsDone,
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
              started: standing.hasBegun,
              unit: goOn.unit.name,
              onPressed: () => openPlace(context, goOn, from: course.name),
            ),
      groups: [
        for (final section in contents.sections)
          (
            id: section.id,
            isDone: standing.isSectionDone(section),
            child: _section(context, section),
          ),
      ],
      sides: sides,
    );
  }

  Widget _section(BuildContext context, Section section) {
    final texts = Texts.of(context);
    final done = standing.doneIn(section);
    final isDone = standing.isSectionDone(section);
    final cubit = context.watch<ContentCubit>();
    final isOpen = cubit.state.openOrClosed[section.id] ?? !isDone;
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
            onTap: () async => cubit.open(section, isOpen: !isOpen),
          ),
          if (isOpen)
            for (final subsection in section.subsections)
              subsectionRow(
                context,
                subsection,
                course: course,
                about: subsection.assignmentKind,
                isDone: standing.isSubsectionDone(subsection),
              ),
        ],
      ),
    );
  }
}
