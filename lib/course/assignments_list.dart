import 'package:material_ui/material_ui.dart';

import '../core/course.dart';
import '../core/parts/page_body.dart';
import '../core/parts/row_group.dart';
import '../core/progress.dart';
import '../l10n/texts.dart';
import 'content_groups.dart';
import 'content_row.dart';
import 'contents.dart';
import 'course_home.dart';
import 'subsection_screen.dart';

/// The assignments of a course, by kind.
class AssignmentsList extends StatelessWidget {
  const AssignmentsList(
    this.course,
    this.home, {
    required this.isWaiting,
    required this.showsCompleted,
    required this.onShowCompleted,
    required this.sides,
    super.key,
  });

  final Course course;
  final CourseHome home;

  /// Whether the grades are still to come. The order of the kinds is theirs.
  final bool isWaiting;
  final bool showsCompleted;
  final ValueChanged<bool> onShowCompleted;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final CourseHome(:contents, :results) = home;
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
        for (final kind in home.assignmentKinds)
          _group(
            context,
            kind,
            contents.assignmentsByKind[kind]!,
            weight: results?.grades?.weights[kind],
          ),
      ],
      showsCompleted: showsCompleted,
      onShowCompleted: onShowCompleted,
      sides: sides,
    );
  }

  /// Makes the words about one [kind]: how many the learner completed, and how
  /// much of the grade it is.
  Text? _note(Texts texts, String kind, int? weight) {
    final done = home.handedIn(kind);
    if (done == null) return null;
    final ofGrade = weight == null
        ? ''
        : ' · $weight% ${texts.courseCourseContainerProgressOfGrade}';
    final Progress(done: completed, :total) = done;
    return Text(
      '${texts.courseCourseProgressCompleted(completed, total)}$ofGrade',
      semanticsLabel:
          '${texts.courseAccessibilityCarouselAssignmentsCompleted(completed, total)}'
          '$ofGrade',
    );
  }

  /// Makes a group for the [assignments] of one [kind], which is [weight] percent
  /// of the grade.
  ContentGroup _group(
    BuildContext context,
    String kind,
    List<PlacedSubsection> assignments, {
    required int? weight,
  }) => (
    id: kind,
    isDone: home.handedIn(kind)?.isAll ?? false,
    child: NamedGroup(
      kind,
      note: _note(Texts.of(context), kind, weight),
      group: RowGroup(
        rows: [
          for (final (:section, :subsection) in assignments)
            subsectionRow(
              context,
              subsection,
              about: section.name,
              isDone: subsection.isHandedIn,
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
    ),
  );
}
