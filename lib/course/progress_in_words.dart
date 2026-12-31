import 'package:material_ui/material_ui.dart';

import '../core/progress.dart';
import '../l10n/texts.dart';

/// Says how many videos the learner watched. Only a screen reader says that it is
/// about videos.
Text videosInWords(Texts texts, Progress videos) {
  final Progress(:done, :total) = videos;
  return Text(
    texts.courseCourseProgressCompleted(done, total),
    semanticsLabel: texts.courseAccessibilityVideoProgressSection(done, total),
  );
}

/// Says how many assignments of a kind the learner completed and, if the app knows
/// their [weight], how many percent of the grade they are. Only a screen reader
/// says that it is about assignments.
Text assignmentsInWords(Texts texts, Progress assignments, {int? weight}) {
  final Progress(:done, :total) = assignments;
  final ofGrade = weight == null
      ? ''
      : ' · $weight% ${texts.courseCourseContainerProgressOfGrade}';
  final completed = texts.courseCourseProgressCompleted(done, total);
  final aloud = texts.courseAccessibilityCarouselAssignmentsCompleted(
    done,
    total,
  );
  return Text('$completed$ofGrade', semanticsLabel: '$aloud$ofGrade');
}
