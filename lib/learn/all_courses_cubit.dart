import '../core/server/answer_cubit.dart';
import '../course/late_completions.dart';
import 'joined_course.dart';
import 'learn_repository.dart';

/// The courses on the All Courses page.
class AllCoursesCubit extends AnswerCubit<AllCourses> {
  AllCoursesCubit(this._repository, LateCompletions lateCompletions)
    : super(changes: lateCompletions.all);

  final LearnRepository _repository;

  @override
  Future<AllCourses?> kept() => _repository.keptAll();

  @override
  Stream<AllCourses> newest() => _repository.newestAll();
}
