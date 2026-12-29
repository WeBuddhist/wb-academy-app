import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart'
    show AppleLogoPainter;

import '../core/parts/buttons.dart';
import '../core/parts/wait.dart';
import '../core/problem_text.dart';
import '../core/replace_screen.dart';
import '../l10n/texts.dart';
import 'phone_accounts.dart';
import 'provider_account.dart';
import 'provider_sign_in_cubit.dart';
import 'sign_up_screen.dart';

/// A button for each kind of account from somewhere else. Opens the sign-up
/// screen if the learner's account is new here.
class ProviderButtons extends StatelessWidget {
  const ProviderButtons({required this.enabled, super.key});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProviderSignInCubit>().state;
    return BlocListener<ProviderSignInCubit, ProviderSignInState>(
      listener: (context, state) {
        final account = state.newcomer;
        if (account != null) {
          replaceScreen(context, SignUpScreen.route(account: account));
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          for (final provider in context.read<PhoneAccounts>().providers)
            _ProviderButton(
              provider: provider,
              busy: state.using == provider,
              onPressed: enabled && !state.busy
                  ? () => context.read<ProviderSignInCubit>().signIn(provider)
                  : null,
            ),
          if (state.problem case final problem?)
            ProblemText(problem.explain(Texts.of(context))),
        ],
      ),
    );
  }
}

/// Looks as the provider asks of every app:
/// https://developers.google.com/identity/branding-guidelines
/// https://developer.apple.com/design/human-interface-guidelines/sign-in-with-apple
class _ProviderButton extends StatelessWidget {
  const _ProviderButton({
    required this.provider,
    required this.busy,
    required this.onPressed,
  });

  final AccountProvider provider;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final isLight = Theme.of(context).brightness == Brightness.light;
    final ButtonColors colors = switch (provider) {
      AccountProvider.google when isLight => (
        background: Colors.white,
        border: const Color(0xFF747775),
        letters: const Color(0xFF1F1F1F),
      ),
      AccountProvider.google => (
        background: const Color(0xFF131314),
        border: const Color(0xFF8E918F),
        letters: const Color(0xFFE3E3E3),
      ),
      AccountProvider.apple when isLight => (
        background: Colors.black,
        border: Colors.black,
        letters: Colors.white,
      ),
      AccountProvider.apple => (
        background: Colors.white,
        border: Colors.white,
        letters: Colors.black,
      ),
    };
    final size = MediaQuery.textScalerOf(context).scale(20);
    return Opacity(
      opacity: onPressed == null && !busy ? 0.5 : 1,
      child: OtherButton(
        colors: colors,
        onPressed: onPressed,
        icon: SizedBox.square(
          dimension: size,
          child: busy
              ? Wait.small(size: size, color: colors.letters)
              : switch (provider) {
                  AccountProvider.google => Image.asset(
                    'assets/images/google.png',
                    excludeFromSemantics: true,
                  ),
                  AccountProvider.apple => Center(
                    child: CustomPaint(
                      size: Size(size * 25 / 31, size),
                      painter: AppleLogoPainter(color: colors.letters),
                    ),
                  ),
                },
        ),
        child: Text(texts.authorizationContinueWithProvider(provider.title)),
      ),
    );
  }
}

/// Between two ways to do the same.
class OrDivider extends StatelessWidget {
  const OrDivider({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Row(
      spacing: 16,
      children: [
        const Expanded(child: Divider()),
        Text(Texts.of(context).authorizationOr),
        const Expanded(child: Divider()),
      ],
    ),
  );
}
