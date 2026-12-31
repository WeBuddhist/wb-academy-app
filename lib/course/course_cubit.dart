import 'dart:async';

import '../core/server/answer_cubit.dart';
import 'course_standing.dart';
import 'course_repository.dart';
import 'results.dart';

/// What is in a course, and how far the learner is, for its page.
class CourseCubit extends AnswerCubit<CourseStanding> {
  CourseCubit(this._repository);

  final CourseRepository _repository;

  /// Whether the results are still to come. They take longer than the contents.
  bool get isWaitingForResults => state.busy && state.answer?.results == null;

  /// The blocks that the learner completed while the course is open. What the
  /// server answers can be from before that.
  final _completed = <String>{};

  @override
  Future<CourseStanding?> kept() => _repository.kept();

  @override
  Stream<CourseStanding> newest() => _repository.newest().map(
    (standing) => _completed.fold(standing, (it, id) => it.withCompleted(id)),
  );

  /// The learner completed the block called [id], and the server knows it. The
  /// course says so at once. Only the server counts the [Results].
  void complete(String id) {
    if (isClosed) return;
    _completed.add(id);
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
    if (standing.contents.subsections.any((it) => it.subsection.isLocked)) {
      unawaited(comeBack());
    }
  }
}
