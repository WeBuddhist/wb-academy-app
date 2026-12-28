import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_cubit.dart';
import 'auth_repository.dart';

class SignInState {
  const SignInState({
    this.busy = false,
    this.needsUsername = false,
    this.needsPassword = false,
    this.problem,
  });

  final bool busy;
  final bool needsUsername;
  final bool needsPassword;
  final SignInProblem? problem;
}

class SignInCubit extends Cubit<SignInState> {
  SignInCubit(this._auth) : super(const SignInState());

  final AuthCubit _auth;

  Future<void> signIn(String username, String password) async {
    if (state.busy) return;
    final trimmed = username.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      emit(
        SignInState(
          needsUsername: trimmed.isEmpty,
          needsPassword: password.isEmpty,
        ),
      );
      return;
    }
    emit(const SignInState(busy: true));
    try {
      // On success the app replaces this screen, so it stays busy until then.
      await _auth.signIn(trimmed, password);
    } on SignInProblem catch (problem) {
      // The learner may have left meanwhile.
      if (!isClosed) emit(SignInState(problem: problem));
    }
  }

  /// The learner left the screen, so a late answer must not sign them in.
  @override
  Future<void> close() {
    if (state.busy) _auth.cancelSignIn();
    return super.close();
  }
}
