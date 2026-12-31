import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/parts/boxes.dart';
import '../core/parts/buttons.dart';
import '../core/problem_text.dart';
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

  Future<void> _send() async {
    final reset = context.read<ResetPasswordCubit>();
    await reset.send(_email.text);
    if (mounted && reset.state.notAnEmail) {
      announce(
        context,
        Texts.of(context).authorizationErrorInvalidEmailAddress,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final state = context.watch<ResetPasswordCubit>().state;
    return SignedOutPage(
      child: switch (state.sentTo) {
        final email? => FormCard(
          isNews: true,
          title: texts.authorizationForgotCheckTitle,
          message: texts.authorizationForgotCheckDescription,
          children: [
            Text(email, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 24),
            MainButton(
              onPressed: () => Navigator.pop(context),
              child: Text(texts.coreSignInLogInBtn),
            ),
          ],
        ),
        null => FormCard(
          title: texts.authorizationForgotTitle,
          message: texts.authorizationForgotDescription,
          children: [
            TextBox(
              label: texts.authorizationSignInEmail,
              controller: _email,
              enabled: !state.busy,
              mistake: state.notAnEmail
                  ? texts.authorizationErrorInvalidEmailAddress
                  : null,
              autofillHints: const [AutofillHints.email],
              keyboard: TextInputType.emailAddress,
              action: TextInputAction.done,
              onChanged: context.read<ResetPasswordCubit>().correct,
              onSubmitted: _send,
            ),
            if (state.problem case final problem?)
              ProblemText(problem.explain(texts)),
            const SizedBox(height: 24),
            MainButton(
              onPressed: _send,
              busy: state.busy,
              child: Text(texts.authorizationForgotRequest),
            ),
          ],
        ),
      },
    );
  }
}
