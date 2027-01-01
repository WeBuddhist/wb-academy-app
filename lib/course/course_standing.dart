import '../core/progress.dart';
import '../core/video_place.dart';
import 'contents.dart';
import 'results.dart';

/// What is in a course, and where the learner stands in it. Every page about the
/// course begins with this.
class CourseStanding {
  const CourseStanding({
    required this.contents,
    required this.lastDone,
    required this.results,
    required this.videoPlaces,
  });

  /// The same, once the learner completed the block called [id]. Nothing
  /// changes if the server said so already.
  CourseStanding withCompleted(String id) =>
      switch (contents.withCompleted(id)) {
        final contents? => CourseStanding(
          contents: contents,
          lastDone: id,
          results: results,
          videoPlaces: videoPlaces,
        ),
        null => this,
      };

  /// The same, once the learner is at these [places] in videos.
  CourseStanding withVideoPlaces(Map<String, VideoPlace> places) =>
      CourseStanding(
        contents: contents,
        lastDone: lastDone,
        results: results,
        videoPlaces: {...videoPlaces, ...places},
      );

  final Contents contents;

  /// The block that the learner completed last. Null if they completed nothing.
  final String? lastDone;

  /// Null if the app doesn't know them yet.
  final Results? results;

  /// How far the learner is in the videos that they began, by the id of each.
  final Map<String, VideoPlace> videoPlaces;

  /// Whether the learner completed anything. Until then, not even a unit with
  /// nothing to complete counts, as on the website.
  bool get hasBegun => lastDone != null;

  /// How many units the learner completed, as the website counts them if the app
  /// knows. Null if there are none.
  Progress? get unitsDone =>
      results?.unitsDone ??
      Progress.of(contents.places, (it) => isUnitDone(it.unit));

  /// How many sections the learner completed. Null if there are none.
  Progress? get sectionsDone => Progress.of([
    for (final section in contents.sections)
      if (doneIn(section) != null) section,
  ], isSectionDone);

  bool isUnitDone(Block unit) => hasBegun && unit.isComplete;

  bool isSubsectionDone(Subsection subsection) =>
      subsection.units.isNotEmpty && subsection.units.every(isUnitDone);

  /// How many of the subsections in [section] the learner completed. Those
  /// without units don't count, as they don't for [unitsDone]. Null if none has
  /// any.
  Progress? doneIn(Section section) => Progress.of([
    for (final subsection in section.subsections)
      if (subsection.units.isNotEmpty) subsection,
  ], isSubsectionDone);

  bool isSectionDone(Section section) => doneIn(section)?.isAll ?? false;

  /// The kinds of assignments in the course, such as "Homework": in the order of
  /// the grades, if the app knows them, or else as they come in the course.
  Set<String> get assignmentKinds => {
    ...?results?.grades?.weights.keys.where(
      contents.assignmentsByKind.containsKey,
    ),
    ...contents.assignmentsByKind.keys,
  };

  bool isLessonDone(Lesson lesson) => hasBegun && lesson.isComplete;

  /// The first unit with something in it that the learner can open and hasn't
  /// completed.
  Place? get nextUnit => contents.places
      .where((it) => !it.subsection.isLocked && !isUnitDone(it.unit))
      .where((it) => it.unit.parts.isNotEmpty)
      .firstOrNull;

  /// How many assignments of one [kind] the learner handed in. Null if there are
  /// none.
  Progress? handedIn(String kind) {
    final isHandedIn = {
      // Staff can hide one once it was due. Only its points are known then.
      for (final it in results?.grades?.kinds[kind] ?? <AssignmentResult>[])
        it.id: it.hasPoints,
      // They can also keep a grade secret. The grades leave that one out.
      for (final (section: _, :subsection)
          in contents.assignmentsByKind[kind] ?? <PlacedSubsection>[])
        subsection.id: subsection.isHandedIn,
    };
    return Progress.of([...isHandedIn.values], (it) => it);
  }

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
