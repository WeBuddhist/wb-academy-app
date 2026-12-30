import '../core/progress.dart';
import 'contents.dart';
import 'results.dart';

/// What course home is about.
class CourseHome {
  const CourseHome({
    required this.contents,
    required this.lastDone,
    required this.results,
  });

  final Contents contents;

  /// The block that the learner completed last. Null if they completed nothing.
  final String? lastDone;

  /// Null if the app doesn't know them yet.
  final Results? results;

  /// How many units the learner completed, as the website counts them if the app
  /// knows. Null if there are none.
  Progress? get unitsDone => results?.unitsDone ?? contents.unitsDone;

  /// How many [assignments] of one kind the learner handed in.
  Progress handedIn(List<Graded> assignments) => Progress(
    done: assignments
        .where(
          // Staff can hide one once it was due. Only its points are known then.
          (it) => contents.assignment(it.id)?.isHandedIn ?? it.hasPoints,
        )
        .length,
    total: assignments.length,
  );

  /// Where the learner goes on: where they completed something last, or else at
  /// the next unit. Null if the course is empty.
  Place? get goOn =>
      switch (lastDone) {
        final last? => contents.whereIs(last),
        null => null,
      } ??
      contents.nextUnit ??
      contents.places.firstOrNull;
}
