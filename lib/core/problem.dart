import '../l10n/texts.dart';

/// Why the app couldn't do what someone asked.
abstract interface class Problem implements Exception {
  /// What to tell them. Most screens show it in a `ProblemText`.
  String explain(Texts texts);
}
