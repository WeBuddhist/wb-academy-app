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

  /// Whether the learner completed anything. Until then, not even a unit with
  /// nothing to complete counts, as on the website.
  bool get hasBegun => lastDone != null;

  /// How many units the learner completed, as the website counts them if the app
  /// knows. Null if there are none.
  Progress? get unitsDone =>
      results?.unitsDone ??
      switch (contents.unitsDone) {
        Progress(:final total) when !hasBegun => Progress(
          done: 0,
          total: total,
        ),
        final done => done,
      };

  /// The first unit that the learner can open and hasn't completed.
  Place? get nextUnit => contents.places
      .where((it) => !it.subsection.isLocked)
      .where((it) => !hasBegun || !it.unit.isComplete)
      .firstOrNull;

  /// How many [assignments] of one kind the learner handed in.
  Progress handedIn(List<AssignmentResult> assignments) => Progress(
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
      nextUnit ??
      contents.places.firstOrNull;
}
