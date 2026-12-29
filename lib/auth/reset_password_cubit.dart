import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/problem.dart';
import 'account_repository.dart';
import 'email.dart';

class ResetPasswordState {
  const ResetPasswordState({
    this.busy = false,
    this.notAnEmail = false,
    this.problem,
    this.sentTo,
  });

  final bool busy;

  /// Whether what was typed isn't an email address.
  final bool notAnEmail;
  final Problem? problem;

  /// The address the email went to, once it has.
  final String? sentTo;
}

class ResetPasswordCubit extends Cubit<ResetPasswordState> {
  ResetPasswordCubit(this._accounts) : super(const ResetPasswordState());

  final AccountRepository _accounts;

  /// The learner types, so what was wrong is out of date.
  void correct() {
    if (!state.busy) emit(const ResetPasswordState());
  }

  Future<void> send(String typed) async {
    if (state.busy) return;
    final email = typed.trim();
    if (!looksLikeEmail(email)) {
      emit(const ResetPasswordState(notAnEmail: true));
      return;
    }
    emit(const ResetPasswordState(busy: true));
    ResetPasswordState next;
    try {
      await _accounts.requestPasswordReset(email);
      next = ResetPasswordState(sentTo: email);
    } on Problem catch (problem) {
      next = ResetPasswordState(problem: problem);
    }
    // The learner may have left meanwhile.
    if (!isClosed) emit(next);
  }
}
