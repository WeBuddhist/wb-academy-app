import '../course/contents.dart';

/// Where a lesson is in a course, and what comes before and after it.
class LessonPlace {
  const LessonPlace._(this._contents, this._subsection, this._lesson);

  /// The place of the lesson that is or has the block called [id]. Null if it
  /// is no longer there, or if there is nothing in the unit called [id].
  static LessonPlace? find(Contents contents, String id) {
    for (final (subsection, placed) in contents.subsections.indexed) {
      final lessons = placed.subsection.lessons;
      final lesson = lessons.indexWhere((it) => it.unit.id == id || it.has(id));
      if (lesson >= 0) return LessonPlace._(contents, subsection, lesson);
    }
    return null;
  }

  final Contents _contents;
  final int _subsection;
  final int _lesson;

  Subsection get subsection => _contents.subsections[_subsection].subsection;
  Lesson get lesson => subsection.lessons[_lesson];

  /// The one before, also in an earlier subsection if the learner can open
  /// that. Null at the beginning.
  Lesson? get previous => _lesson > 0
      ? subsection.lessons[_lesson - 1]
      : _contents.subsections
            .take(_subsection)
            .map((it) => it.subsection)
            .where((it) => !it.isLocked && it.lessons.isNotEmpty)
            .lastOrNull
            ?.lessons
            .last;

  /// The next one in the same subsection. Null at its end.
  Lesson? get next => subsection.lessons.elementAtOrNull(_lesson + 1);

  /// The next subsection that has something in it, or that is locked. Null at
  /// the end of the course.
  Subsection? get nextSubsection => _contents.subsections
      .skip(_subsection + 1)
      .map((it) => it.subsection)
      .where((it) => it.isLocked || it.lessons.isNotEmpty)
      .firstOrNull;
}
