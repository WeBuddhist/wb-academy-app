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

/// The app's one database. After changing a table, run `make database`.
@DriftDatabase(tables: [KeptAnswers])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(LazyDatabase(_open));

  @override
  int get schemaVersion => 1;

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
