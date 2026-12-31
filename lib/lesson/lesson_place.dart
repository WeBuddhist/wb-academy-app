import '../course/contents.dart';

/// Where a lesson is in a course, and what comes before and after it.
class LessonPlace {
  const LessonPlace._(this._contents, this._subsectionAt, this._lessonAt);

  /// The place of the lesson that is the block called [blockId], or has it in
  /// it. For a unit, that of the first lesson in it. Null if there is none, or
  /// no longer.
  static LessonPlace? find(Contents contents, String blockId) {
    for (final (subsectionAt, found) in contents.subsections.indexed) {
      final lessonAt = found.subsection.lessons.indexWhere(
        (it) => it.unit.id == blockId || it.has(blockId),
      );
      if (lessonAt >= 0) return LessonPlace._(contents, subsectionAt, lessonAt);
    }
    return null;
  }

  final Contents _contents;

  /// Counted from 0, among all subsections of the course.
  final int _subsectionAt;

  /// Counted from 0, among the lessons of the [subsection].
  final int _lessonAt;

  Subsection get subsection => _contents.subsections[_subsectionAt].subsection;
  Lesson get lesson => subsection.lessons[_lessonAt];

  /// The one before, also in an earlier subsection if the learner can open
  /// that. Null at the beginning.
  Lesson? get previous => _lessonAt > 0
      ? subsection.lessons[_lessonAt - 1]
      : _contents.subsections
            .take(_subsectionAt)
            .map((it) => it.subsection)
            .where((it) => !it.isLocked && it.lessons.isNotEmpty)
            .lastOrNull
            ?.lessons
            .last;

  /// The next one in the same subsection. Null at its end.
  Lesson? get next => subsection.lessons.elementAtOrNull(_lessonAt + 1);

  /// The next subsection that has something in it, or that is locked. Null at
  /// the end of the course.
  Subsection? get nextSubsection => _contents.subsections
      .skip(_subsectionAt + 1)
      .map((it) => it.subsection)
      .where((it) => it.isLocked || it.lessons.isNotEmpty)
      .firstOrNull;
}
