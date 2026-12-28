import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_repository.dart';
import 'provider_account.dart';

sealed class AuthState {
  const AuthState();
}

/// The app is still finding out.
class AuthOpening extends AuthState {
  const AuthOpening();
}

class SignedOut extends AuthState {
  const SignedOut({this.ended = false});

  /// Whether the sign-in ended without the learner logging out.
  final bool ended;
}

class SignedIn extends AuthState {
  const SignedIn(this.learner);

  final Learner learner;
}

/// Whether someone is signed in, for the whole app.
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthOpening()) {
    _ended = _repository.signInEnded.listen(
      (_) => emit(const SignedOut(ended: true)),
    );
  }

  final AuthRepository _repository;
  late final StreamSubscription<void> _ended;

  /// Call once, when the app opens.
  Future<void> open() async {
    final learner = await _repository.restore();
    if (learner == null) {
      emit(const SignedOut());
    } else {
      _welcome(learner);
    }
  }

  /// Throws a [SignInProblem] if it doesn't work.
  Future<void> signIn(String username, String password) async =>
      _welcome(await _repository.signIn(username, password));

  /// Returns whether anyone here has this [account]. If not, nothing changes.
  ///
  /// Throws a [SignInProblem] if it doesn't work.
  Future<bool> signInWith(ProviderAccount account) async {
    final learner = await _repository.signInWith(account);
    if (learner != null) _welcome(learner);
    return learner != null;
  }

  void cancelSignIn() => _repository.cancelSignIn();

  Future<void> signOut() async {
    await _repository.signOut();
    emit(const SignedOut());
  }

  void _welcome(Learner learner) {
    emit(SignedIn(learner));
    unawaited(_repository.recordVisit());
  }

  @override
  Future<void> close() {
    _ended.cancel();
    return super.close();
  }
}
