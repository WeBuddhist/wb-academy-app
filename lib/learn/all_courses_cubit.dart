import '../core/server/server_cubit.dart';
import 'joined_course.dart';
import 'learn_repository.dart';

/// The courses on the All Courses page.
class AllCoursesCubit extends ServerCubit<AllCourses> {
  AllCoursesCubit(this._repository);

  final LearnRepository _repository;

  @override
  Future<AllCourses?> kept() => _repository.keptAll();

  @override
  Stream<AllCourses> newest() => _repository.newestAll();
}
