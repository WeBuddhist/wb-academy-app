import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

/// What the server answered last, as JSON, under the address it was asked at.
class KeptAnswers extends Table {
  TextColumn get address => text()();
  TextColumn get answer => text()();

  @override
  Set<Column> get primaryKey => {address};
}

/// How far the learner is in each video that they began, in milliseconds. Only the
/// phone knows it.
class KeptVideoPlaces extends Table {
  /// The server's name for it.
  TextColumn get video => text()();
  IntColumn get position => integer()();
  IntColumn get duration => integer()();

  @override
  Set<Column> get primaryKey => {video};
}

/// The app's one database. After changing a table, run `make database`.
@DriftDatabase(tables: [KeptAnswers, KeptVideoPlaces])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(LazyDatabase(_open));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await migrator.createTable(keptVideoPlaces);
    },
  );

  static Future<File> get _file async => File(
    '${(await getApplicationSupportDirectory()).path}/wb_academy.sqlite',
  );

  static Future<void> deleteFile() async {
    try {
      await (await _file).delete();
    } on IOException {
      // It wasn't there.
    }
  }

  static Future<QueryExecutor> _open() async {
    final file = await _file;
    await file.parent.create(recursive: true);
    return NativeDatabase.createInBackground(
      file,
      // What is deleted is really gone, for whoever gets the phone next.
      setup: (database) => database.execute('PRAGMA secure_delete = ON'),
    );
  }
}
