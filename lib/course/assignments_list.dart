import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/page_body.dart';
import '../core/parts/row_group.dart';
import '../l10n/texts.dart';
import 'content_groups.dart';
import 'contents.dart';
import 'course_standing.dart';
import 'progress_in_words.dart';
import 'subsection_row.dart';

/// The assignments of a course, by kind.
class AssignmentsList extends StatelessWidget {
  const AssignmentsList(
    this.course,
    this.standing, {
    required this.isWaiting,
    required this.sides,
    super.key,
  });

  final Course course;
  final CourseStanding standing;

  /// Whether the grades are still to come. The order of the kinds is theirs.
  final bool isWaiting;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final CourseStanding(:contents, :results) = standing;
    if (contents.assignmentsDone == null && contents.assignments.isEmpty) {
      return NothingListed(
        texts.courseErrorAssignmentsUnavailable,
        sides: sides,
      );
    }
    if (isWaiting) {
      return PagePart(sides: sides, top: 16, child: const ContentOutline());
    }
    return ContentGroups(
      done: contents.assignmentsDone,
      doneInWords: (done) => Text(
        texts.courseAccessibilityCarouselAssignmentsCompleted(
          done.done,
          done.total,
        ),
      ),
      // The number also counts those that are hidden or open later, and each step
      // of a task that learners review for each other.
      nothingLeft: contents.assignmentsDone?.isAll ?? false
          ? texts.courseCourseCarouselAllAssignmentsCompleted
          : texts.courseCourseContentNoOpenAssignments,
      groups: [
        for (final kind in standing.assignmentKinds)
          _group(
            context,
            kind,
            contents.assignmentsByKind[kind]!,
            weight: results?.grades?.weights[kind],
          ),
      ],
      sides: sides,
    );
  }

  /// Makes a group for the [assignments] of one [kind], which is [weight] percent
  /// of the grade.
  ContentGroup _group(
    BuildContext context,
    String kind,
    List<PlacedSubsection> assignments, {
    required int? weight,
  }) {
    final done = standing.handedIn(kind);
    return (
      id: kind,
      isDone: done?.isAll ?? false,
      child: NamedGroup(
        kind,
        note: done == null
            ? null
            : assignmentsInWords(Texts.of(context), done, weight: weight),
        group: RowGroup(
          rows: [
            for (final (:section, :subsection) in assignments)
              subsectionRow(
                context,
                subsection,
                course: course,
                about: section.name,
                isDone: subsection.isHandedIn,
              ),
          ],
        ),
      ),
    );
  }
}
