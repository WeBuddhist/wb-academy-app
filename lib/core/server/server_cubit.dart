import 'package:flutter_bloc/flutter_bloc.dart';

import '../problem.dart';

class ServerState<T extends Object> {
  const ServerState({this.answer, this.busy = false, this.problem});

  /// Null until the app knows it.
  final T? answer;

  /// Whether the app is asking for the newest.
  final bool busy;

  /// Why the app couldn't get the newest. Until it can, [answer] is the one from
  /// before.
  final Problem? problem;
}

/// Shows what the server answered last time, and asks for the newest.
abstract class ServerCubit<T extends Object> extends Cubit<ServerState<T>> {
  ServerCubit() : super(const ServerState());

  Future<void>? _refreshing;

  /// The answer from last time, or null if there is none on the phone.
  Future<T?> kept();

  /// Asks the server. Gives more than one answer if some of it takes longer. Each
  /// takes the place of the one before. Throws a [Problem] if it doesn't work.
  Stream<T> newest();

  /// Call once, when the learner arrives.
  Future<void> open() async {
    final kept = await this.kept();
    if (isClosed) return;
    if (kept != null) emit(ServerState(answer: kept));
    await refresh();
  }

  /// Asks for the newest. Whoever asks meanwhile waits for the same answer.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  /// Asks for the newest when the learner comes back to the app. If the app is
  /// asking already, it asks once more: that answer may be from before.
  Future<void> comeBack() async {
    await _refreshing;
    if (!isClosed) await refresh();
  }

  Future<void> _refresh() async {
    emit(ServerState(answer: state.answer, busy: true, problem: state.problem));
    try {
      await for (final answer in newest()) {
        // Nobody is waiting for the rest.
        if (isClosed) return;
        emit(ServerState(answer: answer, busy: true));
      }
      if (!isClosed) emit(ServerState(answer: state.answer));
    } on Problem catch (problem) {
      if (!isClosed) {
        emit(ServerState(answer: state.answer, problem: problem));
      }
    }
  }
}
