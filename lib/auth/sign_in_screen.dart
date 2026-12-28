import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_repository.dart';
import 'sign_in_cubit.dart';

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

  static const _headerColors = [Color(0xFFFFD150), Color(0xFFFF8A24)];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.center,
            colors: _headerColors,
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: BackButton(),
              ),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: _Form(signInEnded: signInEnded),
                  ),
                ),
              ),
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
    final state = context.watch<SignInCubit>().state;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AutofillGroup(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  height: 96,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 24),
                Semantics(
                  header: true,
                  child: Text('Sign in', style: theme.textTheme.displaySmall),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.signInEnded
                      ? 'Your sign-in has ended. Please sign in again.'
                      : 'Welcome back! Sign in to access your courses.',
                  style: theme.textTheme.titleSmall,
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
                    labelText: 'Email or username',
                    errorText: state.needsUsername
                        ? 'Enter your email or username'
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
                    labelText: 'Password',
                    errorText: state.needsPassword
                        ? 'Enter your password'
                        : null,
                    suffixIcon: IconButton(
                      tooltip: _showsPassword
                          ? 'Hide password'
                          : 'Show password',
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
                      _messageFor(problem),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: state.busy ? null : _signIn,
                  child: state.busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: 'Signing in',
                          ),
                        )
                      : const Text('Sign in'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _messageFor(SignInProblem problem) => switch (problem) {
  SignInProblem.wrongPassword => 'Wrong email, username or password',
  SignInProblem.appRefused => "This app can't sign in to the server right now",
  SignInProblem.tooManyTries => 'Too many tries. Wait a minute, then try again',
  SignInProblem.offline => 'Slow or no internet connection',
  SignInProblem.other => 'Something went wrong',
};
