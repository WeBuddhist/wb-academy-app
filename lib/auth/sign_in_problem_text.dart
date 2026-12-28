import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'auth_repository.dart';
import 'form_parts.dart';

/// Tells the learner why signing in didn't work.
class SignInProblemText extends StatelessWidget {
  const SignInProblemText(this.problem, {super.key});

  final SignInProblem problem;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return ProblemText(switch (problem) {
      SignInProblem.wrongPassword => texts.authorizationSignInWrongPassword,
      SignInProblem.disabled => texts.authorizationErrorDisabledAccount,
      SignInProblem.appRefused => texts.authorizationSignInAppRefused,
      SignInProblem.tooManyTries => texts.authorizationSignInTooManyTries,
      SignInProblem.offline => texts.coreErrorSlowOrNoInternetConnection,
      SignInProblem.other => texts.coreErrorUnknownError,
    });
  }
}
