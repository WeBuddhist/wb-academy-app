import 'dart:convert';

import 'database.dart';
import 'video_place.dart';

/// Keeps what is the learner's on the phone, until they log out: the server's
/// answers, for when there is no internet, and how far they are in each video.
///
/// If the database doesn't work, the app does without: it then knows only what
/// the server tells it now.
class LearnerStore {
  AppDatabase _database = AppDatabase();

  /// Changes when the learner logs out.
  Object _stay = Object();

  /// The last answer at [address], or null if there is none.
  Future<Object?> readAnswer(String address) => _ifItWorks(() async {
    final kept = _database.select(_database.keptAnswers)
      ..where((kept) => kept.address.equals(address));
    final answer = (await kept.getSingleOrNull())?.answer;
    return answer == null ? null : jsonDecode(answer);
  });

  Future<void> writeAnswer(String address, Object? answer) => _ifItWorks(
    () => _database
        .into(_database.keptAnswers)
        .insertOnConflictUpdate(
          KeptAnswer(address: address, answer: jsonEncode(answer)),
        ),
  );

  /// Those of the learner who is signed in now.
  VideoPlaces get videoPlaces => VideoPlaces._(this, _stay);

  Future<void> clear() async {
    _stay = Object();
    try {
      await _database.transaction(() async {
        for (final table in _database.allTables) {
          await _database.delete(table).go();
        }
      });
    } on Exception {
      // It is damaged, and stays so for as long as it is open.
      await _ifItWorks(_database.close);
      await AppDatabase.deleteFile();
      _database = AppDatabase();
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

/// How far one learner is in the videos that they began.
class VideoPlaces {
  const VideoPlaces._(this._store, this._stay);

  final LearnerStore _store;
  final Object _stay;

  Future<Map<VideoKey, VideoPlace>> read() async {
    final database = _store._database;
    final kept = await LearnerStore._ifItWorks(
      database.select(database.keptVideoPlaces).get,
    );
    return {
      for (final it in kept ?? const <KeptVideoPlace>[])
        (lesson: it.lesson, video: it.video): VideoPlace(
          Duration(milliseconds: it.position),
          Duration(milliseconds: it.duration),
        ),
    };
  }

  /// Does nothing once the learner has logged out. A video can still be playing
  /// then, and nothing of theirs may stay.
  Future<void> write(VideoKey key, VideoPlace place) async {
    if (!identical(_stay, _store._stay)) return;
    final database = _store._database;
    await LearnerStore._ifItWorks(
      () => database
          .into(database.keptVideoPlaces)
          .insertOnConflictUpdate(
            KeptVideoPlace(
              lesson: key.lesson,
              video: key.video,
              position: place.position.inMilliseconds,
              duration: place.duration.inMilliseconds,
            ),
          ),
    );
  }
}
