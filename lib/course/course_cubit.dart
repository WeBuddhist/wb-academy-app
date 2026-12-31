import '../core/server/answer_cubit.dart';
import 'course_home.dart';
import 'course_repository.dart';

/// What is in a course, and how far the learner is, for its page.
class CourseCubit extends AnswerCubit<CourseHome> {
  CourseCubit(this._repository);

  final CourseRepository _repository;

  /// Whether the results are still to come. They take longer than the contents.
  bool get isWaitingForResults => state.busy && state.answer?.results == null;

  @override
  Future<CourseHome?> kept() => _repository.kept();

  @override
  Stream<CourseHome> newest() => _repository.newest();
}
