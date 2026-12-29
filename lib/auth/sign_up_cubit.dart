import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/problem.dart';
import 'account_repository.dart';
import 'auth_cubit.dart';
import 'provider_account.dart';
import 'sign_up_form.dart';

class SignUpState {
  const SignUpState({
    this.fields,
    this.busy = false,
    this.mistakes = const {},
    this.problem,
    this.providerAccountRefused = false,
    this.accountReady = false,
  });

  /// The form, once the server has described it.
  final List<SignUpField>? fields;
  final bool busy;

  /// What is wrong with each field, by its name. The server can also name
  /// something that isn't in the form.
  final Map<String, SignUpMistake> mistakes;
  final Problem? problem;

  /// Whether the server can't check the account the learner signs up with.
  final bool providerAccountRefused;

  /// Whether the account was made but signing in to it didn't work.
  final bool accountReady;
}

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit(this._accounts, this._auth, {this.account})
    : super(const SignUpState());

  final AccountRepository _accounts;
  final AuthCubit _auth;

  /// What the learner will sign in with, if not with a password.
  final ProviderAccount? account;

  /// Asks the server for the form. Call again if it doesn't work.
  Future<void> open() async {
    emit(const SignUpState(busy: true));
    SignUpState next;
    try {
      next = SignUpState(
        fields: [
          for (final field in await _accounts.signUpForm())
            if (account == null || field.kind != SignUpFieldKind.password)
              field,
        ],
      );
    } on Problem catch (problem) {
      next = SignUpState(problem: problem);
    }
    if (!isClosed) emit(next);
  }

  /// The visitor changes the answer to the field [name], so what was wrong with
  /// it is out of date.
  void correct(String name) {
    if (state.busy || !state.mistakes.containsKey(name)) return;
    emit(
      SignUpState(
        fields: state.fields,
        mistakes: {...state.mistakes}..remove(name),
      ),
    );
  }

  /// Creates an account from what was [typed] in each field, and signs in.
  Future<void> create(Map<String, String> typed) async {
    final fields = state.fields;
    if (state.busy || fields == null) return;
    // The server drops the spaces around every answer, even a password. Signing
    // in with a password that still has them would then fail.
    final answers = {
      for (final MapEntry(:key, :value) in typed.entries) key: value.trim(),
    };
    final mistakes = {
      for (final field in fields)
        field.name: ?field.mistakeIn(answers[field.name] ?? ''),
    };
    if (mistakes.isNotEmpty) {
      emit(SignUpState(fields: fields, mistakes: mistakes));
      return;
    }
    emit(SignUpState(fields: fields, busy: true));
    SignUpState next;
    try {
      await _accounts.createAccount({
        for (final MapEntry(:key, :value) in answers.entries)
          if (value.isNotEmpty) key: value,
      }, account: account);
      // The learner may have left meanwhile.
      if (isClosed) return;
      // On success the app replaces this screen, so it stays busy until then.
      if (await _signIn(answers)) return;
      next = SignUpState(fields: fields, accountReady: true);
    } on AnswersRefused catch (refusal) {
      next = SignUpState(fields: fields, mistakes: refusal.reasons);
    } on ProviderAccountRefused {
      next = SignUpState(fields: fields, providerAccountRefused: true);
    } on Problem catch (problem) {
      next = SignUpState(fields: fields, problem: problem);
    }
    if (!isClosed) emit(next);
  }

  /// Whether the new account lets the learner in.
  Future<bool> _signIn(Map<String, String> answers) async {
    try {
      if (account case final account?) return await _auth.signInWith(account);
      await _auth.signIn(answers['email'] ?? '', answers['password'] ?? '');
      return true;
    } on Problem {
      return false;
    }
  }

  /// The learner left the screen, so a late answer must not sign them in.
  @override
  Future<void> close() {
    if (state.busy) _auth.cancelSignIn();
    return super.close();
  }
}
