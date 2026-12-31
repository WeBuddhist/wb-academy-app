import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import '../brand.dart';
import 'keyboard_press.dart';
import 'look.dart';

/// Asks [question] before doing something someone could regret. Answers whether
/// they chose [yes]. The other answer is "Cancel", unless there is a [no].
Future<bool> ask(
  BuildContext context, {
  required String title,
  required String question,
  required String yes,
  String? no,
}) async =>
    await _openWindow(
      context,
      title: title,
      message: question,
      answers: {false: no ?? Texts.of(context).coreAlertCancel, true: yes},
      risky: true,
    ) ??
    false;

/// Says [message], and offers what someone can do next. The first of [answers]
/// is what most people want. Answers null if they closed it.
Future<T?> offer<T extends Object>(
  BuildContext context, {
  required String message,
  required Map<T, String> answers,
  String? title,
}) => _openWindow(
  context,
  title: title,
  message: message,
  answers: usesCupertino(context)
      ? answers
      // Android has that one at the end.
      : Map.fromEntries(answers.entries.toList().reversed),
);

/// Opens the phone's own window, with a button for each of [answers] in that
/// order. Someone could regret the [risky] one, if there is one.
Future<T?> _openWindow<T extends Object>(
  BuildContext context, {
  required String? title,
  required String message,
  required Map<T, String> answers,
  T? risky,
}) {
  if (!usesCupertino(context)) {
    return showDialog<T>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: title == null ? null : Text(title),
        content: Text(message),
        actions: [
          for (final MapEntry(key: answer, value: label) in answers.entries)
            TextButton(
              onPressed: () => Navigator.pop(context, answer),
              child: Text(label),
            ),
        ],
      ),
    );
  }
  return showCupertinoDialog<T>(
    context: context,
    // An iPhone waits for an answer to a risky question.
    barrierDismissible: risky == null,
    builder: (context) {
      // Cupertino's alert takes the colours of the app, but not its fonts.
      final textTheme = Theme.of(context).textTheme;
      return CupertinoAlertDialog(
        title: title == null ? null : Text(title, style: textTheme.titleMedium),
        content: Text(message, style: textTheme.bodyMedium),
        actions: [
          for (final MapEntry(key: answer, value: label) in answers.entries)
            _Answer(
              label,
              risky: answer == risky,
              onPressed: () => Navigator.pop(context, answer),
            ),
        ],
      );
    },
  );
}

/// Tells someone something, such as that what they wanted didn't work. Done when
/// they have read it or, on Android, at once.
Future<void> tell(BuildContext context, String message) async {
  if (!usesCupertino(context)) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    return;
  }
  final textTheme = Theme.of(context).textTheme;
  await showCupertinoDialog<void>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      content: Text(message, style: textTheme.bodyLarge),
      actions: [
        _Answer(
          MaterialLocalizations.of(context).okButtonLabel,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );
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
