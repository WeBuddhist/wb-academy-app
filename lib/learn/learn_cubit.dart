import '../core/server/server_cubit.dart';
import 'learn_repository.dart';
import 'my_courses.dart';

/// The courses on the Learn tab.
class LearnCubit extends ServerCubit<MyCourses> {
  LearnCubit(this._repository);

  final LearnRepository _repository;

  @override
  Future<MyCourses?> kept() => _repository.kept();

  @override
  Stream<MyCourses> newest() => Stream.fromFuture(_repository.newest());
}
