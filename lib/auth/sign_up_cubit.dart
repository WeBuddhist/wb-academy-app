import 'package:flutter_bloc/flutter_bloc.dart';

import 'account_repository.dart';
import 'auth_cubit.dart';
import 'auth_repository.dart';
import 'sign_up_form.dart';

class SignUpState {
  const SignUpState({
    this.fields,
    this.busy = false,
    this.mistakes = const {},
    this.problem,
    this.accountReady = false,
  });

  /// The form, once the server has described it.
  final List<SignUpField>? fields;
  final bool busy;

  /// What is wrong with each field, by its name. The server can also name
  /// something that isn't in the form.
  final Map<String, SignUpMistake> mistakes;
  final AccountProblem? problem;

  /// Whether the account was made but signing in to it didn't work.
  final bool accountReady;
}

class SignUpCubit extends Cubit<SignUpState> {
  SignUpCubit(this._accounts, this._auth) : super(const SignUpState());

  final AccountRepository _accounts;
  final AuthCubit _auth;

  /// Asks the server for the form. Call again if it doesn't work.
  Future<void> open() async {
    emit(const SignUpState(busy: true));
    SignUpState next;
    try {
      next = SignUpState(fields: await _accounts.signUpForm());
    } on AccountProblem catch (problem) {
      next = SignUpState(problem: problem);
    }
    if (!isClosed) emit(next);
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
      });
      // The learner may have left meanwhile.
      if (isClosed) return;
      // On success the app replaces this screen, so it stays busy until then.
      await _auth.signIn(answers['email'] ?? '', answers['password'] ?? '');
      return;
    } on AnswersRefused catch (refusal) {
      next = SignUpState(fields: fields, mistakes: refusal.reasons);
    } on AccountProblem catch (problem) {
      next = SignUpState(fields: fields, problem: problem);
    } on SignInProblem {
      next = SignUpState(fields: fields, accountReady: true);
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
