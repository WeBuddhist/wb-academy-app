import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import 'look.dart';

/// Asks [question] before doing something someone could regret. Answers whether
/// they chose [yes].
Future<bool> ask(
  BuildContext context, {
  required String title,
  required String question,
  required String yes,
}) async {
  final cancel = Texts.of(context).coreAlertCancel;
  final answer = usesCupertino(context)
      ? await showCupertinoDialog<bool>(
          context: context,
          builder: (context) =>
              _CupertinoQuestion(title, question, cancel, yes),
        )
      : await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            scrollable: true,
            title: Text(title),
            content: Text(question),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(cancel),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(yes),
              ),
            ],
          ),
        );
  return answer ?? false;
}

/// Tells someone that what they wanted didn't work.
void tell(BuildContext context, String problem) {
  if (!usesCupertino(context)) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(problem)));
    return;
  }
  final ThemeData(:colorScheme, :textTheme) = Theme.of(context);
  showCupertinoDialog<void>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      content: Text(problem, style: textTheme.bodyLarge),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          textStyle: textTheme.bodyLarge!.copyWith(
            color: colorScheme.secondary,
          ),
          onPressed: () => Navigator.pop(context),
          child: Text(MaterialLocalizations.of(context).okButtonLabel),
        ),
      ],
    ),
  );
}

class _CupertinoQuestion extends StatelessWidget {
  const _CupertinoQuestion(this.title, this.question, this.cancel, this.yes);

  final String title;
  final String question;
  final String cancel;
  final String yes;

  @override
  Widget build(BuildContext context) {
    final ThemeData(:colorScheme, :textTheme) = Theme.of(context);
    // Cupertino's alert takes the colours of the app, but not its fonts.
    TextStyle action(Color color) =>
        textTheme.bodyLarge!.copyWith(color: color);
    return CupertinoAlertDialog(
      title: Text(title, style: textTheme.titleMedium),
      content: Text(question, style: textTheme.bodyMedium),
      actions: [
        CupertinoDialogAction(
          isDefaultAction: true,
          textStyle: action(colorScheme.secondary),
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancel),
        ),
        CupertinoDialogAction(
          isDestructiveAction: true,
          textStyle: action(colorScheme.error),
          onPressed: () => Navigator.pop(context, true),
          child: Text(yes),
        ),
      ],
    );
  }
}
