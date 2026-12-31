import 'dart:async';

import '../core/server/answer_cubit.dart';
import 'course_standing.dart';
import 'course_repository.dart';
import 'late_completions.dart';
import 'results.dart';

/// What is in a course, and how far the learner is, for its page.
class CourseCubit extends AnswerCubit<CourseStanding> {
  CourseCubit(this._repository, this._lateCompletions);

  final CourseRepository _repository;
  final LateCompletions _lateCompletions;

  /// Whether the results are still to come. They take longer than the contents.
  bool get isWaitingForResults => state.busy && state.answer?.results == null;

  /// The blocks that the learner completed while the course is open. What the
  /// server answers can be from before that.
  final _completed = <String>{};

  /// Whether the learner is in a lesson. The app asks for the server's numbers
  /// when they come back from it.
  bool _isInLesson = false;

  /// What [comeBack] is doing, until it is done.
  Future<void>? _comingBack;

  @override
  Future<CourseStanding?> kept() => _repository.kept();

  @override
  Stream<CourseStanding> newest() => _repository.newest().map(
    (standing) => _completed.fold(standing, (it, id) => it.withCompleted(id)),
  );

  @override
  Future<void> comeBack() {
    late final Future<void> comingBack;
    comingBack = super.comeBack().whenComplete(() {
      if (identical(comingBack, _comingBack)) _comingBack = null;
    });
    return _comingBack = comingBack;
  }

  /// Asks again after [lesson], where the learner may complete something.
  Future<void> comeBackFromLesson(Future<void> lesson) async {
    _isInLesson = true;
    await lesson;
    _isInLesson = false;
    await comeBack();
  }

  /// Done when the app knows what is open by now, or that it can't find out.
  /// What the learner completed can have opened something, here or on the
  /// website.
  Future<void> findOutWhatIsOpen() => _comingBack ?? comeBack();

  /// The learner completed the block called [id], and the server knows it. The
  /// course says so at once. Only the server counts the [Results].
  ///
  /// It can come after the learner left the lesson, or the course.
  void complete(String id) {
    if (!_completed.add(id)) return;
    if (!_isInLesson) _lateCompletions.add();
    if (isClosed) return;
    final standing = state.answer;
    if (standing == null) return;
    emit(
      AnswerState(
        answer: standing.withCompleted(id),
        busy: state.busy,
        problem: state.problem,
      ),
    );
    // One of them may open now. Otherwise the server can wait until the learner
    // comes back from the lesson.
    final isAnyLocked = standing.contents.subsections.any(
      (it) => it.subsection.isLocked,
    );
    if (isAnyLocked || !_isInLesson) unawaited(comeBack());
  }
}
