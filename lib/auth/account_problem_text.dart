import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'account_repository.dart';
import 'form_parts.dart';

/// Tells a visitor why the server didn't do what they asked.
class AccountProblemText extends StatelessWidget {
  const AccountProblemText(
    this.problem, {
    required this.tooManyTries,
    super.key,
  });

  final AccountProblem problem;

  /// What to say when the server wants them to wait, which differs in length.
  final String tooManyTries;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    return ProblemText(switch (problem) {
      AccountProblem.tooManyTries => tooManyTries,
      AccountProblem.offline => texts.coreErrorSlowOrNoInternetConnection,
      AccountProblem.other => texts.coreErrorUnknownError,
    });
  }
}
