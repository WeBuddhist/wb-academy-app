import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../l10n/texts.dart';
import 'auth_repository.dart';
import 'email.dart';
import 'form_parts.dart';
import 'reset_password_screen.dart';
import 'sign_in_cubit.dart';
import 'sign_up_screen.dart';
import 'signed_out_page.dart';

/// Why the learner sees the sign-in screen, if they didn't ask for it.
enum SignInReason { signInEnded, accountReady }

class SignInScreen extends StatelessWidget {
  const SignInScreen._({required this.reason, required this.username});

  /// Opens the screen with [username] filled in.
  static Route<void> route({SignInReason? reason, String username = ''}) =>
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (context) => SignInCubit(context.read()),
          child: SignInScreen._(reason: reason, username: username),
        ),
      );

  final SignInReason? reason;
  final String username;

  @override
  Widget build(BuildContext context) {
    return SignedOutPage(
      child: _Form(reason: reason, username: username),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.reason, required this.username});

  final SignInReason? reason;
  final String username;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _username = TextEditingController(text: widget.username);
  final _password = TextEditingController();

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _signIn() =>
      context.read<SignInCubit>().signIn(_username.text, _password.text);

  void _resetPassword() {
    final typed = _username.text.trim();
    Navigator.of(context).push(
      ResetPasswordScreen.route(email: looksLikeEmail(typed) ? typed : ''),
    );
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final state = context.watch<SignInCubit>().state;
    return BlocListener<SignInCubit, SignInState>(
      listener: (context, state) {
        if (state.needsUsername) {
          announce(context, texts.authorizationSignInEnterEmailOrUsername);
        } else if (state.needsPassword) {
          announce(context, texts.authorizationSignInEnterPassword);
        }
      },
      child: FormCard(
        title: texts.coreSignInLogInBtn,
        message: switch (widget.reason) {
          SignInReason.signInEnded => texts.authorizationSignInEnded,
          SignInReason.accountReady => texts.authorizationSignInAccountReady,
          null => texts.authorizationSignInWelcomeBack,
        },
        children: [
          Labelled(
            texts.authorizationSignInEmailOrUsername,
            child: TextField(
              controller: _username,
              enabled: !state.busy,
              autocorrect: false,
              autofillHints: const [AutofillHints.username],
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                errorText: state.needsUsername
                    ? texts.authorizationSignInEnterEmailOrUsername
                    : null,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Labelled(
            texts.authorizationSignInPassword,
            child: PasswordField(
              controller: _password,
              enabled: !state.busy,
              onSubmitted: _signIn,
              decoration: InputDecoration(
                errorText: state.needsPassword
                    ? texts.authorizationSignInEnterPassword
                    : null,
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: state.busy ? null : _resetPassword,
              child: Text(texts.authorizationSignInForgotPassBtn),
            ),
          ),
          if (state.problem case final problem?)
            ProblemText(_messageFor(problem, texts)),
          const SizedBox(height: 12),
          SendButton(
            label: texts.coreSignInLogInBtn,
            busy: state.busy,
            onPressed: _signIn,
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: state.busy
                ? null
                : () =>
                      Navigator.of(context)
                          .pushReplacement(SignUpScreen.route()),
            child: Text(texts.authorizationSignUpCreateAccountBtn),
          ),
        ],
      ),
    );
  }
}

String _messageFor(SignInProblem problem, Texts texts) => switch (problem) {
  SignInProblem.wrongPassword => texts.authorizationSignInWrongPassword,
  SignInProblem.appRefused => texts.authorizationSignInAppRefused,
  SignInProblem.tooManyTries => texts.authorizationSignInTooManyTries,
  SignInProblem.offline => texts.coreErrorSlowOrNoInternetConnection,
  SignInProblem.other => texts.coreErrorUnknownError,
};
