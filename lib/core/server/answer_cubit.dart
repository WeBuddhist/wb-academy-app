import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../problem.dart';

class AnswerState<T extends Object> {
  const AnswerState({this.answer, this.busy = false, this.problem});

  /// Null until the app knows it.
  final T? answer;

  /// Whether the app is asking for the newest.
  final bool busy;

  /// Why the app couldn't get the newest. Until it can, [answer] is the one from
  /// before.
  final Problem? problem;
}

/// Shows what the server answered last time, and asks for the newest.
abstract class AnswerCubit<T extends Object> extends Cubit<AnswerState<T>> {
  /// Asks again each time [changes] says that the answer isn't right any more.
  AnswerCubit({Stream<void>? changes}) : super(const AnswerState()) {
    _changes = changes?.listen((_) => comeBack());
  }

  StreamSubscription<void>? _changes;

  /// Completes when the first answer to the latest [refresh] is here.
  Completer<void>? _first;

  /// Whether the last [refresh] went wrong only after its first answer. The next
  /// first answer then doesn't solve the problem yet.
  bool _isRestMissing = false;

  /// The answer from last time, or null if there is none on the phone.
  Future<T?> kept();

  /// Asks the server. Gives more than one answer if some of it takes longer. Each
  /// takes the place of the one before. Throws a [Problem] if it doesn't work.
  Stream<T> newest();

  /// Call once, when the learner arrives.
  Future<void> open() async {
    final kept = await this.kept();
    if (isClosed) return;
    if (kept != null) emit(AnswerState(answer: kept));
    await refresh();
  }

  /// Asks for the newest, and is done when the first answer is here. Whoever asks
  /// before that waits for the same answer. After that, the app begins again
  /// instead of waiting for what takes longer.
  Future<void> refresh() {
    if (_first case final first? when !first.isCompleted) return first.future;
    final first = _first = Completer<void>();
    unawaited(_ask(first));
    return first.future;
  }

  /// Asks for the newest when the learner comes back. If the app is asking already,
  /// it asks once more: that answer may be from before.
  Future<void> comeBack() async {
    await _first?.future;
    if (!isClosed) await refresh();
  }

  /// Does the same after [page], where the learner may have completed something.
  Future<void> comeBackFrom(Future<void> page) async {
    await page;
    await comeBack();
  }

  @override
  Future<void> close() {
    unawaited(_changes?.cancel());
    return super.close();
  }

  Future<void> _ask(Completer<void> first) async {
    // Nobody is waiting for the rest.
    bool isTooLate() => isClosed || !identical(first, _first);
    emit(AnswerState(answer: state.answer, busy: true, problem: state.problem));
    try {
      await for (final answer in newest()) {
        if (isTooLate()) return;
        emit(
          AnswerState(
            answer: answer,
            busy: true,
            problem: _isRestMissing ? state.problem : null,
          ),
        );
        if (!first.isCompleted) first.complete();
      }
      if (isTooLate()) return;
      _isRestMissing = false;
      emit(AnswerState(answer: state.answer));
    } on Problem catch (problem) {
      if (isTooLate()) return;
      _isRestMissing = first.isCompleted;
      emit(AnswerState(answer: state.answer, problem: problem));
    } finally {
      if (!first.isCompleted) first.complete();
    }
  }
}
