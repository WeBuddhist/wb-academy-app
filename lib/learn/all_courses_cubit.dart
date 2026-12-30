import '../core/server/answer_cubit.dart';
import 'joined_course.dart';
import 'learn_repository.dart';

/// The courses on the All Courses page.
class AllCoursesCubit extends AnswerCubit<AllCourses> {
  AllCoursesCubit(this._repository);

  final LearnRepository _repository;

  @override
  Future<AllCourses?> kept() => _repository.keptAll();

  @override
  Stream<AllCourses> newest() => _repository.newestAll();
}
