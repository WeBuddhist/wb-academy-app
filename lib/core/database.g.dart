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

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $KeptAnswersTable keptAnswers = $KeptAnswersTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [keptAnswers];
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

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$KeptAnswersTableTableManager get keptAnswers =>
      $$KeptAnswersTableTableManager(_db, _db.keptAnswers);
}
