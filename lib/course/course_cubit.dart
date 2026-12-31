import '../core/server/answer_cubit.dart';
import 'course_standing.dart';
import 'course_repository.dart';

/// What is in a course, and how far the learner is, for its page.
class CourseCubit extends AnswerCubit<CourseStanding> {
  CourseCubit(this._repository);

  final CourseRepository _repository;

  /// Whether the results are still to come. They take longer than the contents.
  bool get isWaitingForResults => state.busy && state.answer?.results == null;

  @override
  Future<CourseStanding?> kept() => _repository.kept();

  @override
  Stream<CourseStanding> newest() => _repository.newest();
}
