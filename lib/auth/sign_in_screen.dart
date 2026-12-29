import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/problem_text.dart';
import '../core/replace_screen.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'email.dart';
import 'form_parts.dart';
import 'phone_accounts.dart';
import 'provider_buttons.dart';
import 'provider_sign_in_cubit.dart';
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
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider(create: (context) => SignInCubit(context.read())),
            BlocProvider(
              create: (context) =>
                  ProviderSignInCubit(context.read(), context.read()),
            ),
          ],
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

  Future<void> _signIn() async {
    final signIn = context.read<SignInCubit>();
    await signIn.signIn(_username.text, _password.text);
    if (!mounted) return;
    final texts = Texts.of(context);
    if (signIn.state.needsUsername) {
      announce(context, texts.authorizationSignInEnterEmailOrUsername);
    } else if (signIn.state.needsPassword) {
      announce(context, texts.authorizationSignInEnterPassword);
    }
  }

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
    final enabled =
        !state.busy && !context.watch<ProviderSignInCubit>().state.busy;
    return FormCard(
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
            enabled: enabled,
            style: fieldText,
            strutStyle: fieldLines,
            autocorrect: false,
            autofillHints: const [AutofillHints.username],
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            onChanged: (_) =>
                context.read<SignInCubit>().correct(username: true),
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
            enabled: enabled,
            onChanged: () =>
                context.read<SignInCubit>().correct(password: true),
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
            onPressed: enabled ? _resetPassword : null,
            child: Text(texts.authorizationSignInForgotPassBtn),
          ),
        ),
        if (state.problem case final problem?)
          ProblemText(problem.explain(texts)),
        const SizedBox(height: 12),
        SendButton(
          label: texts.coreSignInLogInBtn,
          busy: state.busy,
          onPressed: enabled ? _signIn : null,
        ),
        if (context.read<PhoneAccounts>().providers.isNotEmpty) ...[
          const OrDivider(),
          ProviderButtons(enabled: !state.busy),
        ],
        const SizedBox(height: 12),
        TextButton(
          onPressed: enabled
              ? () => replaceScreen(context, SignUpScreen.route())
              : null,
          child: Text(texts.authorizationSignUpCreateAccountBtn),
        ),
      ],
    );
  }
}
