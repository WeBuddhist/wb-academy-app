import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'auth_repository.dart';
import 'sign_in_cubit.dart';
import 'welcome_backdrop.dart';

class SignInScreen extends StatelessWidget {
  const SignInScreen._({required this.signInEnded});

  /// Opens the screen. [signInEnded] tells the learner why they see it.
  static Route<void> route({bool signInEnded = false}) =>
      MaterialPageRoute<void>(
        builder: (_) => BlocProvider(
          create: (context) => SignInCubit(context.read()),
          child: SignInScreen._(signInEnded: signInEnded),
        ),
      );

  final bool signInEnded;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: WelcomeBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: BackButton(),
              ),
              Expanded(child: _Form(signInEnded: signInEnded)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.signInEnded});

  final bool signInEnded;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _showsPassword = false;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  void _signIn() =>
      context.read<SignInCubit>().signIn(_username.text, _password.text);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final texts = Texts.of(context);
    final state = context.watch<SignInCubit>().state;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: _Card(
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    height: 72,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: Text(
                      texts.coreSignInLogInBtn,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.signInEnded
                        ? texts.authorizationSignInEnded
                        : texts.authorizationSignInWelcomeBack,
                    style: theme.textTheme.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _username,
                    enabled: !state.busy,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.username],
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: texts.authorizationSignInEmailOrUsername,
                      errorText: state.needsUsername
                          ? texts.authorizationSignInEnterEmailOrUsername
                          : null,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _password,
                    enabled: !state.busy,
                    obscureText: !_showsPassword,
                    autofillHints: const [AutofillHints.password],
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _signIn(),
                    decoration: InputDecoration(
                      labelText: texts.authorizationSignInPassword,
                      errorText: state.needsPassword
                          ? texts.authorizationSignInEnterPassword
                          : null,
                      suffixIcon: IconButton(
                        tooltip: _showsPassword
                            ? texts.authorizationSignInHidePassword
                            : texts.coreAccessibilityShowPassword,
                        icon: Icon(
                          _showsPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () =>
                            setState(() => _showsPassword = !_showsPassword),
                      ),
                    ),
                  ),
                  if (state.problem case final problem?) ...[
                    const SizedBox(height: 18),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _messageFor(problem, texts),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: state.busy ? null : _signIn,
                    child: state.busy
                        ? SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              semanticsLabel:
                                  texts.authorizationSignInInProgress,
                            ),
                          )
                        : Text(texts.coreSignInLogInBtn),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The white card the website puts its sign-in form in.
class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: const BorderRadius.all(Radius.circular(20)),
      boxShadow: const [
        BoxShadow(
          color: Color(0x1A5A280A),
          offset: Offset(0, 8),
          blurRadius: 48,
        ),
      ],
    ),
    child: Padding(padding: const EdgeInsets.all(24), child: child),
  );
}

String _messageFor(SignInProblem problem, Texts texts) => switch (problem) {
  SignInProblem.wrongPassword => texts.authorizationSignInWrongPassword,
  SignInProblem.appRefused => texts.authorizationSignInAppRefused,
  SignInProblem.tooManyTries => texts.authorizationSignInTooManyTries,
  SignInProblem.offline => texts.coreErrorSlowOrNoInternetConnection,
  SignInProblem.other => texts.coreErrorUnknownError,
};
