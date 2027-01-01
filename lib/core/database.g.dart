// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $KeptAnswersTable extends KeptAnswers
    with TableInfo<$KeptAnswersTable, KeptAnswer> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KeptAnswersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerMeta = const VerificationMeta('answer');
  @override
  late final GeneratedColumn<String> answer = GeneratedColumn<String>(
    'answer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [address, answer];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kept_answers';
  @override
  VerificationContext validateIntegrity(
    Insertable<KeptAnswer> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('answer')) {
      context.handle(
        _answerMeta,
        answer.isAcceptableOrUnknown(data['answer']!, _answerMeta),
      );
    } else if (isInserting) {
      context.missing(_answerMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {address};
  @override
  KeptAnswer map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KeptAnswer(
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      answer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer'],
      )!,
    );
  }

  @override
  $KeptAnswersTable createAlias(String alias) {
    return $KeptAnswersTable(attachedDatabase, alias);
  }
}

class KeptAnswer extends DataClass implements Insertable<KeptAnswer> {
  final String address;
  final String answer;
  const KeptAnswer({required this.address, required this.answer});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['address'] = Variable<String>(address);
    map['answer'] = Variable<String>(answer);
    return map;
  }

  KeptAnswersCompanion toCompanion(bool nullToAbsent) {
    return KeptAnswersCompanion(address: Value(address), answer: Value(answer));
  }

  factory KeptAnswer.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KeptAnswer(
      address: serializer.fromJson<String>(json['address']),
      answer: serializer.fromJson<String>(json['answer']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'address': serializer.toJson<String>(address),
      'answer': serializer.toJson<String>(answer),
    };
  }

  KeptAnswer copyWith({String? address, String? answer}) => KeptAnswer(
    address: address ?? this.address,
    answer: answer ?? this.answer,
  );
  KeptAnswer copyWithCompanion(KeptAnswersCompanion data) {
    return KeptAnswer(
      address: data.address.present ? data.address.value : this.address,
      answer: data.answer.present ? data.answer.value : this.answer,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KeptAnswer(')
          ..write('address: $address, ')
          ..write('answer: $answer')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(address, answer);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeptAnswer &&
          other.address == this.address &&
          other.answer == this.answer);
}

class KeptAnswersCompanion extends UpdateCompanion<KeptAnswer> {
  final Value<String> address;
  final Value<String> answer;
  final Value<int> rowid;
  const KeptAnswersCompanion({
    this.address = const Value.absent(),
    this.answer = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KeptAnswersCompanion.insert({
    required String address,
    required String answer,
    this.rowid = const Value.absent(),
  }) : address = Value(address),
       answer = Value(answer);
  static Insertable<KeptAnswer> custom({
    Expression<String>? address,
    Expression<String>? answer,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (address != null) 'address': address,
      if (answer != null) 'answer': answer,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KeptAnswersCompanion copyWith({
    Value<String>? address,
    Value<String>? answer,
    Value<int>? rowid,
  }) {
    return KeptAnswersCompanion(
      address: address ?? this.address,
      answer: answer ?? this.answer,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (answer.present) {
      map['answer'] = Variable<String>(answer.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KeptAnswersCompanion(')
          ..write('address: $address, ')
          ..write('answer: $answer, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $KeptVideoPlacesTable extends KeptVideoPlaces
    with TableInfo<$KeptVideoPlacesTable, KeptVideoPlace> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $KeptVideoPlacesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _lessonMeta = const VerificationMeta('lesson');
  @override
  late final GeneratedColumn<String> lesson = GeneratedColumn<String>(
    'lesson',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _videoMeta = const VerificationMeta('video');
  @override
  late final GeneratedColumn<String> video = GeneratedColumn<String>(
    'video',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationMeta = const VerificationMeta(
    'duration',
  );
  @override
  late final GeneratedColumn<int> duration = GeneratedColumn<int>(
    'duration',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [lesson, video, position, duration];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'kept_video_places';
  @override
  VerificationContext validateIntegrity(
    Insertable<KeptVideoPlace> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('lesson')) {
      context.handle(
        _lessonMeta,
        lesson.isAcceptableOrUnknown(data['lesson']!, _lessonMeta),
      );
    } else if (isInserting) {
      context.missing(_lessonMeta);
    }
    if (data.containsKey('video')) {
      context.handle(
        _videoMeta,
        video.isAcceptableOrUnknown(data['video']!, _videoMeta),
      );
    } else if (isInserting) {
      context.missing(_videoMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('duration')) {
      context.handle(
        _durationMeta,
        duration.isAcceptableOrUnknown(data['duration']!, _durationMeta),
      );
    } else if (isInserting) {
      context.missing(_durationMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {lesson, video};
  @override
  KeptVideoPlace map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return KeptVideoPlace(
      lesson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}lesson'],
      )!,
      video: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}video'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      duration: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration'],
      )!,
    );
  }

  @override
  $KeptVideoPlacesTable createAlias(String alias) {
    return $KeptVideoPlacesTable(attachedDatabase, alias);
  }
}

class KeptVideoPlace extends DataClass implements Insertable<KeptVideoPlace> {
  /// The server's name for the lesson that it is in.
  final String lesson;

  /// Its own name, on YouTube.
  final String video;
  final int position;
  final int duration;
  const KeptVideoPlace({
    required this.lesson,
    required this.video,
    required this.position,
    required this.duration,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['lesson'] = Variable<String>(lesson);
    map['video'] = Variable<String>(video);
    map['position'] = Variable<int>(position);
    map['duration'] = Variable<int>(duration);
    return map;
  }

  KeptVideoPlacesCompanion toCompanion(bool nullToAbsent) {
    return KeptVideoPlacesCompanion(
      lesson: Value(lesson),
      video: Value(video),
      position: Value(position),
      duration: Value(duration),
    );
  }

  factory KeptVideoPlace.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return KeptVideoPlace(
      lesson: serializer.fromJson<String>(json['lesson']),
      video: serializer.fromJson<String>(json['video']),
      position: serializer.fromJson<int>(json['position']),
      duration: serializer.fromJson<int>(json['duration']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'lesson': serializer.toJson<String>(lesson),
      'video': serializer.toJson<String>(video),
      'position': serializer.toJson<int>(position),
      'duration': serializer.toJson<int>(duration),
    };
  }

  KeptVideoPlace copyWith({
    String? lesson,
    String? video,
    int? position,
    int? duration,
  }) => KeptVideoPlace(
    lesson: lesson ?? this.lesson,
    video: video ?? this.video,
    position: position ?? this.position,
    duration: duration ?? this.duration,
  );
  KeptVideoPlace copyWithCompanion(KeptVideoPlacesCompanion data) {
    return KeptVideoPlace(
      lesson: data.lesson.present ? data.lesson.value : this.lesson,
      video: data.video.present ? data.video.value : this.video,
      position: data.position.present ? data.position.value : this.position,
      duration: data.duration.present ? data.duration.value : this.duration,
    );
  }

  @override
  String toString() {
    return (StringBuffer('KeptVideoPlace(')
          ..write('lesson: $lesson, ')
          ..write('video: $video, ')
          ..write('position: $position, ')
          ..write('duration: $duration')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(lesson, video, position, duration);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is KeptVideoPlace &&
          other.lesson == this.lesson &&
          other.video == this.video &&
          other.position == this.position &&
          other.duration == this.duration);
}

class KeptVideoPlacesCompanion extends UpdateCompanion<KeptVideoPlace> {
  final Value<String> lesson;
  final Value<String> video;
  final Value<int> position;
  final Value<int> duration;
  final Value<int> rowid;
  const KeptVideoPlacesCompanion({
    this.lesson = const Value.absent(),
    this.video = const Value.absent(),
    this.position = const Value.absent(),
    this.duration = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  KeptVideoPlacesCompanion.insert({
    required String lesson,
    required String video,
    required int position,
    required int duration,
    this.rowid = const Value.absent(),
  }) : lesson = Value(lesson),
       video = Value(video),
       position = Value(position),
       duration = Value(duration);
  static Insertable<KeptVideoPlace> custom({
    Expression<String>? lesson,
    Expression<String>? video,
    Expression<int>? position,
    Expression<int>? duration,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (lesson != null) 'lesson': lesson,
      if (video != null) 'video': video,
      if (position != null) 'position': position,
      if (duration != null) 'duration': duration,
      if (rowid != null) 'rowid': rowid,
    });
  }

  KeptVideoPlacesCompanion copyWith({
    Value<String>? lesson,
    Value<String>? video,
    Value<int>? position,
    Value<int>? duration,
    Value<int>? rowid,
  }) {
    return KeptVideoPlacesCompanion(
      lesson: lesson ?? this.lesson,
      video: video ?? this.video,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (lesson.present) {
      map['lesson'] = Variable<String>(lesson.value);
    }
    if (video.present) {
      map['video'] = Variable<String>(video.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (duration.present) {
      map['duration'] = Variable<int>(duration.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('KeptVideoPlacesCompanion(')
          ..write('lesson: $lesson, ')
          ..write('video: $video, ')
          ..write('position: $position, ')
          ..write('duration: $duration, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $KeptAnswersTable keptAnswers = $KeptAnswersTable(this);
  late final $KeptVideoPlacesTable keptVideoPlaces = $KeptVideoPlacesTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    keptAnswers,
    keptVideoPlaces,
  ];
}

typedef $$KeptAnswersTableCreateCompanionBuilder =
    KeptAnswersCompanion Function({
      required String address,
      required String answer,
      Value<int> rowid,
    });
typedef $$KeptAnswersTableUpdateCompanionBuilder =
    KeptAnswersCompanion Function({
      Value<String> address,
      Value<String> answer,
      Value<int> rowid,
    });

class $$KeptAnswersTableFilterComposer
    extends Composer<_$AppDatabase, $KeptAnswersTable> {
  $$KeptAnswersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KeptAnswersTableOrderingComposer
    extends Composer<_$AppDatabase, $KeptAnswersTable> {
  $$KeptAnswersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KeptAnswersTableAnnotationComposer
    extends Composer<_$AppDatabase, $KeptAnswersTable> {
  $$KeptAnswersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<String> get answer =>
      $composableBuilder(column: $table.answer, builder: (column) => column);
}

class $$KeptAnswersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KeptAnswersTable,
          KeptAnswer,
          $$KeptAnswersTableFilterComposer,
          $$KeptAnswersTableOrderingComposer,
          $$KeptAnswersTableAnnotationComposer,
          $$KeptAnswersTableCreateCompanionBuilder,
          $$KeptAnswersTableUpdateCompanionBuilder,
          (
            KeptAnswer,
            BaseReferences<_$AppDatabase, $KeptAnswersTable, KeptAnswer>,
          ),
          KeptAnswer,
          PrefetchHooks Function()
        > {
  $$KeptAnswersTableTableManager(_$AppDatabase db, $KeptAnswersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KeptAnswersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KeptAnswersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KeptAnswersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> address = const Value.absent(),
                Value<String> answer = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KeptAnswersCompanion(
                address: address,
                answer: answer,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String address,
                required String answer,
                Value<int> rowid = const Value.absent(),
              }) => KeptAnswersCompanion.insert(
                address: address,
                answer: answer,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KeptAnswersTable, KeptAnswer>(table),
                  BaseReferences<_$AppDatabase, $KeptAnswersTable, KeptAnswer>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KeptAnswersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KeptAnswersTable,
      KeptAnswer,
      $$KeptAnswersTableFilterComposer,
      $$KeptAnswersTableOrderingComposer,
      $$KeptAnswersTableAnnotationComposer,
      $$KeptAnswersTableCreateCompanionBuilder,
      $$KeptAnswersTableUpdateCompanionBuilder,
      (
        KeptAnswer,
        BaseReferences<_$AppDatabase, $KeptAnswersTable, KeptAnswer>,
      ),
      KeptAnswer,
      PrefetchHooks Function()
    >;
typedef $$KeptVideoPlacesTableCreateCompanionBuilder =
    KeptVideoPlacesCompanion Function({
      required String lesson,
      required String video,
      required int position,
      required int duration,
      Value<int> rowid,
    });
typedef $$KeptVideoPlacesTableUpdateCompanionBuilder =
    KeptVideoPlacesCompanion Function({
      Value<String> lesson,
      Value<String> video,
      Value<int> position,
      Value<int> duration,
      Value<int> rowid,
    });

class $$KeptVideoPlacesTableFilterComposer
    extends Composer<_$AppDatabase, $KeptVideoPlacesTable> {
  $$KeptVideoPlacesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get lesson => $composableBuilder(
    column: $table.lesson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get video => $composableBuilder(
    column: $table.video,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnFilters(column),
  );
}

class $$KeptVideoPlacesTableOrderingComposer
    extends Composer<_$AppDatabase, $KeptVideoPlacesTable> {
  $$KeptVideoPlacesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get lesson => $composableBuilder(
    column: $table.lesson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get video => $composableBuilder(
    column: $table.video,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get duration => $composableBuilder(
    column: $table.duration,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$KeptVideoPlacesTableAnnotationComposer
    extends Composer<_$AppDatabase, $KeptVideoPlacesTable> {
  $$KeptVideoPlacesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get lesson =>
      $composableBuilder(column: $table.lesson, builder: (column) => column);

  GeneratedColumn<String> get video =>
      $composableBuilder(column: $table.video, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<int> get duration =>
      $composableBuilder(column: $table.duration, builder: (column) => column);
}

class $$KeptVideoPlacesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $KeptVideoPlacesTable,
          KeptVideoPlace,
          $$KeptVideoPlacesTableFilterComposer,
          $$KeptVideoPlacesTableOrderingComposer,
          $$KeptVideoPlacesTableAnnotationComposer,
          $$KeptVideoPlacesTableCreateCompanionBuilder,
          $$KeptVideoPlacesTableUpdateCompanionBuilder,
          (
            KeptVideoPlace,
            BaseReferences<
              _$AppDatabase,
              $KeptVideoPlacesTable,
              KeptVideoPlace
            >,
          ),
          KeptVideoPlace,
          PrefetchHooks Function()
        > {
  $$KeptVideoPlacesTableTableManager(
    _$AppDatabase db,
    $KeptVideoPlacesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$KeptVideoPlacesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$KeptVideoPlacesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$KeptVideoPlacesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> lesson = const Value.absent(),
                Value<String> video = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<int> duration = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => KeptVideoPlacesCompanion(
                lesson: lesson,
                video: video,
                position: position,
                duration: duration,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String lesson,
                required String video,
                required int position,
                required int duration,
                Value<int> rowid = const Value.absent(),
              }) => KeptVideoPlacesCompanion.insert(
                lesson: lesson,
                video: video,
                position: position,
                duration: duration,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$KeptVideoPlacesTable, KeptVideoPlace>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $KeptVideoPlacesTable,
                    KeptVideoPlace
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$KeptVideoPlacesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $KeptVideoPlacesTable,
      KeptVideoPlace,
      $$KeptVideoPlacesTableFilterComposer,
      $$KeptVideoPlacesTableOrderingComposer,
      $$KeptVideoPlacesTableAnnotationComposer,
      $$KeptVideoPlacesTableCreateCompanionBuilder,
      $$KeptVideoPlacesTableUpdateCompanionBuilder,
      (
        KeptVideoPlace,
        BaseReferences<_$AppDatabase, $KeptVideoPlacesTable, KeptVideoPlace>,
      ),
      KeptVideoPlace,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$KeptAnswersTableTableManager get keptAnswers =>
      $$KeptAnswersTableTableManager(_db, _db.keptAnswers);
  $$KeptVideoPlacesTableTableManager get keptVideoPlaces =>
      $$KeptVideoPlacesTableTableManager(_db, _db.keptVideoPlaces);
}
