import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_cubit.dart';
import 'auth_repository.dart';
import 'phone_accounts.dart';
import 'provider_account.dart';

class ProviderSignInState {
  const ProviderSignInState({this.using, this.problem, this.newcomer});

  /// Whose account the learner is using right now, if any.
  final AccountProvider? using;
  bool get busy => using != null;

  final SignInProblem? problem;

  /// An account nobody here has yet, so its owner still has to sign up.
  final ProviderAccount? newcomer;
}

/// Signs in with an account from somewhere else.
class ProviderSignInCubit extends Cubit<ProviderSignInState> {
  ProviderSignInCubit(this._phone, this._auth)
    : super(const ProviderSignInState());

  final PhoneAccounts _phone;
  final AuthCubit _auth;

  Future<void> signIn(AccountProvider provider) async {
    if (state.busy) return;
    emit(ProviderSignInState(using: provider));
    ProviderSignInState next;
    try {
      final account = await _phone.ask(provider);
      // The learner may have left meanwhile.
      if (isClosed) return;
      // On success the app replaces this screen, so it stays busy until then.
      if (account != null && await _auth.signInWith(account)) return;
      next = ProviderSignInState(newcomer: account);
    } on SignInProblem catch (problem) {
      next = ProviderSignInState(problem: problem);
    }
    if (!isClosed) emit(next);
  }

  /// The learner left the screen, so a late answer must not sign them in.
  @override
  Future<void> close() {
    if (state.busy) _auth.cancelSignIn();
    return super.close();
  }
}
