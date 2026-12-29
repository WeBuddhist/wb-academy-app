import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/problem_text.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'form_parts.dart';
import 'reset_password_cubit.dart';
import 'signed_out_page.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen._({required this.email});

  /// Opens the screen with [email] filled in.
  static Route<void> route({required String email}) => MaterialPageRoute<void>(
    builder: (_) => BlocProvider(
      create: (context) => ResetPasswordCubit(context.read()),
      child: ResetPasswordScreen._(email: email),
    ),
  );

  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _send() => context.read<ResetPasswordCubit>().send(_email.text);

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final state = context.watch<ResetPasswordCubit>().state;
    return BlocListener<ResetPasswordCubit, ResetPasswordState>(
      listener: (context, state) {
        if (state.notAnEmail) {
          announce(context, texts.authorizationErrorInvalidEmailAddress);
        }
      },
      child: SignedOutPage(
        child: switch (state.sentTo) {
          final email? => FormCard(
            isNews: true,
            title: texts.authorizationForgotCheckTitle,
            message: texts.authorizationForgotCheckDescription,
            children: [
              Text(email, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(texts.coreSignInLogInBtn),
              ),
            ],
          ),
          null => FormCard(
            title: texts.authorizationForgotTitle,
            message: texts.authorizationForgotDescription,
            children: [
              Labelled(
                texts.authorizationSignInEmail,
                child: TextField(
                  controller: _email,
                  enabled: !state.busy,
                  style: fieldText,
                  strutStyle: fieldLines,
                  autocorrect: false,
                  autofillHints: const [AutofillHints.email],
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    errorText: state.notAnEmail
                        ? texts.authorizationErrorInvalidEmailAddress
                        : null,
                  ),
                ),
              ),
              if (state.problem case final problem?)
                ProblemText(problem.explain(texts)),
              const SizedBox(height: 24),
              SendButton(
                label: texts.authorizationForgotRequest,
                busy: state.busy,
                onPressed: _send,
              ),
            ],
          ),
        },
      ),
    );
  }
}
