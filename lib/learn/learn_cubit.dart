import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/problem.dart';
import 'learn_repository.dart';
import 'my_courses.dart';

class LearnState {
  const LearnState({this.courses, this.busy = false, this.problem});

  /// Null until the app knows them.
  final MyCourses? courses;

  /// Whether the app is asking for the newest.
  final bool busy;

  /// Why the app couldn't get the newest courses. Until it can, [courses] are
  /// the ones from before.
  final Problem? problem;
}

/// The courses on the Learn tab.
class LearnCubit extends Cubit<LearnState> {
  LearnCubit(this._repository) : super(const LearnState());

  final LearnRepository _repository;
  Future<void>? _refreshing;

  /// Shows the courses from last time, if any, and asks for the newest. Call
  /// once, when the learner arrives.
  Future<void> open() async {
    final kept = await _repository.kept();
    if (isClosed) return;
    if (kept != null) emit(LearnState(courses: kept));
    await refresh();
  }

  /// Asks for the newest courses. Whoever asks meanwhile waits for the same
  /// answer.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  /// Asks for the newest courses when the learner comes back to the app. If the
  /// app is asking already, it asks once more: that answer may be from before.
  Future<void> comeBack() async {
    await _refreshing;
    if (!isClosed) await refresh();
  }

  Future<void> _refresh() async {
    emit(
      LearnState(courses: state.courses, busy: true, problem: state.problem),
    );
    LearnState next;
    try {
      next = LearnState(courses: await _repository.newest());
    } on Problem catch (problem) {
      next = LearnState(courses: state.courses, problem: problem);
    }
    if (!isClosed) emit(next);
  }
}
