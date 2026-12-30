import '../core/server/server_cubit.dart';
import 'joined_course.dart';
import 'learn_repository.dart';

/// The courses on the All Courses page.
class AllCoursesCubit extends ServerCubit<List<JoinedCourse>> {
  AllCoursesCubit(this._repository);

  final LearnRepository _repository;

  @override
  Future<List<JoinedCourse>?> kept() => _repository.keptAll();

  @override
  Stream<List<JoinedCourse>> newest() => _repository.newestAll();
}
