import '../core/server/answer_cubit.dart';
import '../course/late_completions.dart';
import 'learn_repository.dart';
import 'my_courses.dart';

/// The courses on the Learn tab.
class LearnCubit extends AnswerCubit<MyCourses> {
  LearnCubit(this._repository, LateCompletions lateCompletions)
    : super(changes: lateCompletions.all);

  final LearnRepository _repository;

  @override
  Future<MyCourses?> kept() => _repository.kept();

  @override
  Stream<MyCourses> newest() => Stream.fromFuture(_repository.newest());
}
