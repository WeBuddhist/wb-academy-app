import 'dart:convert';

import '../database.dart';

/// Keeps the server's answers on the phone, for when there is no internet.
///
/// If the database doesn't work, the app does without: it then knows only what
/// the server tells it now.
class AnswerStore {
  AnswerStore(this._database);

  final AppDatabase _database;

  /// The last answer at [address], or null if there is none.
  Future<Object?> read(String address) => _ifItWorks(() async {
    final kept = _database.select(_database.keptAnswers)
      ..where((kept) => kept.address.equals(address));
    final answer = (await kept.getSingleOrNull())?.answer;
    return answer == null ? null : jsonDecode(answer);
  });

  Future<void> write(String address, Object? answer) => _ifItWorks(
    () => _database
        .into(_database.keptAnswers)
        .insertOnConflictUpdate(
          KeptAnswer(address: address, answer: jsonEncode(answer)),
        ),
  );

  Future<void> clear() async {
    try {
      await _database.delete(_database.keptAnswers).go();
    } on Exception {
      // It is damaged. Without its file, the app begins a new one next time.
      await AppDatabase.deleteFile();
    }
  }

  static Future<T?> _ifItWorks<T>(Future<T?> Function() action) async {
    try {
      return await action();
    } on Exception {
      return null;
    }
  }
}
