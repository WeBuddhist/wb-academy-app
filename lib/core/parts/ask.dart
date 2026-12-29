import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import '../brand.dart';
import 'keyboard_press.dart';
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
  final textTheme = Theme.of(context).textTheme;
  showCupertinoDialog<void>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      content: Text(problem, style: textTheme.bodyLarge),
      actions: [
        _Answer(
          MaterialLocalizations.of(context).okButtonLabel,
          onPressed: () => Navigator.pop(context),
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
    // Cupertino's alert takes the colours of the app, but not its fonts.
    final textTheme = Theme.of(context).textTheme;
    return CupertinoAlertDialog(
      title: Text(title, style: textTheme.titleMedium),
      content: Text(question, style: textTheme.bodyMedium),
      actions: [
        _Answer(cancel, onPressed: () => Navigator.pop(context, false)),
        _Answer(
          yes,
          risky: true,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
  }
}

/// A button below an iPhone's alert.
class _Answer extends StatelessWidget {
  const _Answer(this.label, {required this.onPressed, this.risky = false});

  final String label;
  final VoidCallback onPressed;

  /// Whether someone could regret it.
  final bool risky;

  @override
  Widget build(BuildContext context) {
    final ThemeData(:colorScheme, :textTheme) = Theme.of(context);
    return KeyboardPress(
      onPress: onPressed,
      // The alert would cut off square ones.
      shape: const RoundedSuperellipseBorder(borderRadius: Brand.cardCorners),
      child: CupertinoDialogAction(
        isDefaultAction: !risky,
        isDestructiveAction: risky,
        textStyle: textTheme.bodyLarge!.copyWith(
          color: risky ? colorScheme.error : colorScheme.secondary,
        ),
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}
