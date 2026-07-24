// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $ViewCacheTable extends ViewCache
    with TableInfo<$ViewCacheTable, ViewCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ViewCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'view_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<ViewCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ViewCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ViewCacheData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $ViewCacheTable createAlias(String alias) {
    return $ViewCacheTable(attachedDatabase, alias);
  }
}

class ViewCacheData extends DataClass implements Insertable<ViewCacheData> {
  final String id;
  final String payload;
  const ViewCacheData({required this.id, required this.payload});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  ViewCacheCompanion toCompanion(bool nullToAbsent) {
    return ViewCacheCompanion(id: Value(id), payload: Value(payload));
  }

  factory ViewCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ViewCacheData(
      id: serializer.fromJson<String>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'payload': serializer.toJson<String>(payload),
    };
  }

  ViewCacheData copyWith({String? id, String? payload}) =>
      ViewCacheData(id: id ?? this.id, payload: payload ?? this.payload);
  ViewCacheData copyWithCompanion(ViewCacheCompanion data) {
    return ViewCacheData(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ViewCacheData(')
          ..write('id: $id, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ViewCacheData &&
          other.id == this.id &&
          other.payload == this.payload);
}

class ViewCacheCompanion extends UpdateCompanion<ViewCacheData> {
  final Value<String> id;
  final Value<String> payload;
  final Value<int> rowid;
  const ViewCacheCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ViewCacheCompanion.insert({
    required String id,
    required String payload,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       payload = Value(payload);
  static Insertable<ViewCacheData> custom({
    Expression<String>? id,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ViewCacheCompanion copyWith({
    Value<String>? id,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return ViewCacheCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ViewCacheCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ViewCacheTable viewCache = $ViewCacheTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [viewCache];
}

typedef $$ViewCacheTableCreateCompanionBuilder =
    ViewCacheCompanion Function({
      required String id,
      required String payload,
      Value<int> rowid,
    });
typedef $$ViewCacheTableUpdateCompanionBuilder =
    ViewCacheCompanion Function({
      Value<String> id,
      Value<String> payload,
      Value<int> rowid,
    });

class $$ViewCacheTableFilterComposer
    extends Composer<_$AppDatabase, $ViewCacheTable> {
  $$ViewCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ViewCacheTableOrderingComposer
    extends Composer<_$AppDatabase, $ViewCacheTable> {
  $$ViewCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ViewCacheTableAnnotationComposer
    extends Composer<_$AppDatabase, $ViewCacheTable> {
  $$ViewCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$ViewCacheTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ViewCacheTable,
          ViewCacheData,
          $$ViewCacheTableFilterComposer,
          $$ViewCacheTableOrderingComposer,
          $$ViewCacheTableAnnotationComposer,
          $$ViewCacheTableCreateCompanionBuilder,
          $$ViewCacheTableUpdateCompanionBuilder,
          (
            ViewCacheData,
            BaseReferences<_$AppDatabase, $ViewCacheTable, ViewCacheData>,
          ),
          ViewCacheData,
          PrefetchHooks Function()
        > {
  $$ViewCacheTableTableManager(_$AppDatabase db, $ViewCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ViewCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ViewCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ViewCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ViewCacheCompanion(id: id, payload: payload, rowid: rowid),
          createCompanionCallback:
              ({
                required String id,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => ViewCacheCompanion.insert(
                id: id,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ViewCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ViewCacheTable,
      ViewCacheData,
      $$ViewCacheTableFilterComposer,
      $$ViewCacheTableOrderingComposer,
      $$ViewCacheTableAnnotationComposer,
      $$ViewCacheTableCreateCompanionBuilder,
      $$ViewCacheTableUpdateCompanionBuilder,
      (
        ViewCacheData,
        BaseReferences<_$AppDatabase, $ViewCacheTable, ViewCacheData>,
      ),
      ViewCacheData,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ViewCacheTableTableManager get viewCache =>
      $$ViewCacheTableTableManager(_db, _db.viewCache);
}
