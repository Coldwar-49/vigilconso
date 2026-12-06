// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $RecallsTable extends Recalls with TableInfo<$RecallsTable, Recall> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecallsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _datePublicationMeta =
      const VerificationMeta('datePublication');
  @override
  late final GeneratedColumn<DateTime> datePublication =
      GeneratedColumn<DateTime>('date_publication', aliasedName, true,
          type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _categorieMeta =
      const VerificationMeta('categorie');
  @override
  late final GeneratedColumn<String> categorie = GeneratedColumn<String>(
      'categorie', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _marqueMeta = const VerificationMeta('marque');
  @override
  late final GeneratedColumn<String> marque = GeneratedColumn<String>(
      'marque', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _rawMeta = const VerificationMeta('raw');
  @override
  late final GeneratedColumn<String> raw = GeneratedColumn<String>(
      'raw', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [id, datePublication, categorie, marque, raw];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recalls';
  @override
  VerificationContext validateIntegrity(Insertable<Recall> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('date_publication')) {
      context.handle(
          _datePublicationMeta,
          datePublication.isAcceptableOrUnknown(
              data['date_publication']!, _datePublicationMeta));
    }
    if (data.containsKey('categorie')) {
      context.handle(_categorieMeta,
          categorie.isAcceptableOrUnknown(data['categorie']!, _categorieMeta));
    }
    if (data.containsKey('marque')) {
      context.handle(_marqueMeta,
          marque.isAcceptableOrUnknown(data['marque']!, _marqueMeta));
    }
    if (data.containsKey('raw')) {
      context.handle(
          _rawMeta, raw.isAcceptableOrUnknown(data['raw']!, _rawMeta));
    } else if (isInserting) {
      context.missing(_rawMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  Recall map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return Recall(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      datePublication: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}date_publication']),
      categorie: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}categorie']),
      marque: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}marque']),
      raw: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}raw'])!,
    );
  }

  @override
  $RecallsTable createAlias(String alias) {
    return $RecallsTable(attachedDatabase, alias);
  }
}

class Recall extends DataClass implements Insertable<Recall> {
  final int id;
  final DateTime? datePublication;
  final String? categorie;
  final String? marque;
  final String raw;
  const Recall(
      {required this.id,
      this.datePublication,
      this.categorie,
      this.marque,
      required this.raw});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || datePublication != null) {
      map['date_publication'] = Variable<DateTime>(datePublication);
    }
    if (!nullToAbsent || categorie != null) {
      map['categorie'] = Variable<String>(categorie);
    }
    if (!nullToAbsent || marque != null) {
      map['marque'] = Variable<String>(marque);
    }
    map['raw'] = Variable<String>(raw);
    return map;
  }

  RecallsCompanion toCompanion(bool nullToAbsent) {
    return RecallsCompanion(
      id: Value(id),
      datePublication: datePublication == null && nullToAbsent
          ? const Value.absent()
          : Value(datePublication),
      categorie: categorie == null && nullToAbsent
          ? const Value.absent()
          : Value(categorie),
      marque:
          marque == null && nullToAbsent ? const Value.absent() : Value(marque),
      raw: Value(raw),
    );
  }

  factory Recall.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return Recall(
      id: serializer.fromJson<int>(json['id']),
      datePublication: serializer.fromJson<DateTime?>(json['datePublication']),
      categorie: serializer.fromJson<String?>(json['categorie']),
      marque: serializer.fromJson<String?>(json['marque']),
      raw: serializer.fromJson<String>(json['raw']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'datePublication': serializer.toJson<DateTime?>(datePublication),
      'categorie': serializer.toJson<String?>(categorie),
      'marque': serializer.toJson<String?>(marque),
      'raw': serializer.toJson<String>(raw),
    };
  }

  Recall copyWith(
          {int? id,
          Value<DateTime?> datePublication = const Value.absent(),
          Value<String?> categorie = const Value.absent(),
          Value<String?> marque = const Value.absent(),
          String? raw}) =>
      Recall(
        id: id ?? this.id,
        datePublication: datePublication.present
            ? datePublication.value
            : this.datePublication,
        categorie: categorie.present ? categorie.value : this.categorie,
        marque: marque.present ? marque.value : this.marque,
        raw: raw ?? this.raw,
      );
  Recall copyWithCompanion(RecallsCompanion data) {
    return Recall(
      id: data.id.present ? data.id.value : this.id,
      datePublication: data.datePublication.present
          ? data.datePublication.value
          : this.datePublication,
      categorie: data.categorie.present ? data.categorie.value : this.categorie,
      marque: data.marque.present ? data.marque.value : this.marque,
      raw: data.raw.present ? data.raw.value : this.raw,
    );
  }

  @override
  String toString() {
    return (StringBuffer('Recall(')
          ..write('id: $id, ')
          ..write('datePublication: $datePublication, ')
          ..write('categorie: $categorie, ')
          ..write('marque: $marque, ')
          ..write('raw: $raw')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, datePublication, categorie, marque, raw);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Recall &&
          other.id == this.id &&
          other.datePublication == this.datePublication &&
          other.categorie == this.categorie &&
          other.marque == this.marque &&
          other.raw == this.raw);
}

class RecallsCompanion extends UpdateCompanion<Recall> {
  final Value<int> id;
  final Value<DateTime?> datePublication;
  final Value<String?> categorie;
  final Value<String?> marque;
  final Value<String> raw;
  const RecallsCompanion({
    this.id = const Value.absent(),
    this.datePublication = const Value.absent(),
    this.categorie = const Value.absent(),
    this.marque = const Value.absent(),
    this.raw = const Value.absent(),
  });
  RecallsCompanion.insert({
    this.id = const Value.absent(),
    this.datePublication = const Value.absent(),
    this.categorie = const Value.absent(),
    this.marque = const Value.absent(),
    required String raw,
  }) : raw = Value(raw);
  static Insertable<Recall> custom({
    Expression<int>? id,
    Expression<DateTime>? datePublication,
    Expression<String>? categorie,
    Expression<String>? marque,
    Expression<String>? raw,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (datePublication != null) 'date_publication': datePublication,
      if (categorie != null) 'categorie': categorie,
      if (marque != null) 'marque': marque,
      if (raw != null) 'raw': raw,
    });
  }

  RecallsCompanion copyWith(
      {Value<int>? id,
      Value<DateTime?>? datePublication,
      Value<String?>? categorie,
      Value<String?>? marque,
      Value<String>? raw}) {
    return RecallsCompanion(
      id: id ?? this.id,
      datePublication: datePublication ?? this.datePublication,
      categorie: categorie ?? this.categorie,
      marque: marque ?? this.marque,
      raw: raw ?? this.raw,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (datePublication.present) {
      map['date_publication'] = Variable<DateTime>(datePublication.value);
    }
    if (categorie.present) {
      map['categorie'] = Variable<String>(categorie.value);
    }
    if (marque.present) {
      map['marque'] = Variable<String>(marque.value);
    }
    if (raw.present) {
      map['raw'] = Variable<String>(raw.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecallsCompanion(')
          ..write('id: $id, ')
          ..write('datePublication: $datePublication, ')
          ..write('categorie: $categorie, ')
          ..write('marque: $marque, ')
          ..write('raw: $raw')
          ..write(')'))
        .toString();
  }
}

class $RecallGtinsTable extends RecallGtins
    with TableInfo<$RecallGtinsTable, RecallGtin> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecallGtinsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _gtinMeta = const VerificationMeta('gtin');
  @override
  late final GeneratedColumn<String> gtin = GeneratedColumn<String>(
      'gtin', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _recallIdMeta =
      const VerificationMeta('recallId');
  @override
  late final GeneratedColumn<int> recallId = GeneratedColumn<int>(
      'recall_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [gtin, recallId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recall_gtins';
  @override
  VerificationContext validateIntegrity(Insertable<RecallGtin> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('gtin')) {
      context.handle(
          _gtinMeta, gtin.isAcceptableOrUnknown(data['gtin']!, _gtinMeta));
    } else if (isInserting) {
      context.missing(_gtinMeta);
    }
    if (data.containsKey('recall_id')) {
      context.handle(_recallIdMeta,
          recallId.isAcceptableOrUnknown(data['recall_id']!, _recallIdMeta));
    } else if (isInserting) {
      context.missing(_recallIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {gtin, recallId};
  @override
  RecallGtin map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecallGtin(
      gtin: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}gtin'])!,
      recallId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}recall_id'])!,
    );
  }

  @override
  $RecallGtinsTable createAlias(String alias) {
    return $RecallGtinsTable(attachedDatabase, alias);
  }
}

class RecallGtin extends DataClass implements Insertable<RecallGtin> {
  final String gtin;
  final int recallId;
  const RecallGtin({required this.gtin, required this.recallId});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['gtin'] = Variable<String>(gtin);
    map['recall_id'] = Variable<int>(recallId);
    return map;
  }

  RecallGtinsCompanion toCompanion(bool nullToAbsent) {
    return RecallGtinsCompanion(
      gtin: Value(gtin),
      recallId: Value(recallId),
    );
  }

  factory RecallGtin.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecallGtin(
      gtin: serializer.fromJson<String>(json['gtin']),
      recallId: serializer.fromJson<int>(json['recallId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'gtin': serializer.toJson<String>(gtin),
      'recallId': serializer.toJson<int>(recallId),
    };
  }

  RecallGtin copyWith({String? gtin, int? recallId}) => RecallGtin(
        gtin: gtin ?? this.gtin,
        recallId: recallId ?? this.recallId,
      );
  RecallGtin copyWithCompanion(RecallGtinsCompanion data) {
    return RecallGtin(
      gtin: data.gtin.present ? data.gtin.value : this.gtin,
      recallId: data.recallId.present ? data.recallId.value : this.recallId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecallGtin(')
          ..write('gtin: $gtin, ')
          ..write('recallId: $recallId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(gtin, recallId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecallGtin &&
          other.gtin == this.gtin &&
          other.recallId == this.recallId);
}

class RecallGtinsCompanion extends UpdateCompanion<RecallGtin> {
  final Value<String> gtin;
  final Value<int> recallId;
  final Value<int> rowid;
  const RecallGtinsCompanion({
    this.gtin = const Value.absent(),
    this.recallId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RecallGtinsCompanion.insert({
    required String gtin,
    required int recallId,
    this.rowid = const Value.absent(),
  })  : gtin = Value(gtin),
        recallId = Value(recallId);
  static Insertable<RecallGtin> custom({
    Expression<String>? gtin,
    Expression<int>? recallId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (gtin != null) 'gtin': gtin,
      if (recallId != null) 'recall_id': recallId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RecallGtinsCompanion copyWith(
      {Value<String>? gtin, Value<int>? recallId, Value<int>? rowid}) {
    return RecallGtinsCompanion(
      gtin: gtin ?? this.gtin,
      recallId: recallId ?? this.recallId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (gtin.present) {
      map['gtin'] = Variable<String>(gtin.value);
    }
    if (recallId.present) {
      map['recall_id'] = Variable<int>(recallId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecallGtinsCompanion(')
          ..write('gtin: $gtin, ')
          ..write('recallId: $recallId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncStateTable extends SyncState
    with TableInfo<$SyncStateTable, SyncStateData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_state';
  @override
  VerificationContext validateIntegrity(Insertable<SyncStateData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncStateData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncStateData(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SyncStateTable createAlias(String alias) {
    return $SyncStateTable(attachedDatabase, alias);
  }
}

class SyncStateData extends DataClass implements Insertable<SyncStateData> {
  final String key;
  final String value;
  const SyncStateData({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncStateCompanion toCompanion(bool nullToAbsent) {
    return SyncStateCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SyncStateData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncStateData(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncStateData copyWith({String? key, String? value}) => SyncStateData(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SyncStateData copyWithCompanion(SyncStateCompanion data) {
    return SyncStateData(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateData(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncStateData &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncStateCompanion extends UpdateCompanion<SyncStateData> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncStateCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncStateCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SyncStateData> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncStateCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SyncStateCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncStateCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $RecallsTable recalls = $RecallsTable(this);
  late final $RecallGtinsTable recallGtins = $RecallGtinsTable(this);
  late final $SyncStateTable syncState = $SyncStateTable(this);
  late final Index recallsDate = Index('recalls_date',
      'CREATE INDEX recalls_date ON recalls (date_publication)');
  late final Index recallGtinsGtin = Index('recall_gtins_gtin',
      'CREATE INDEX recall_gtins_gtin ON recall_gtins (gtin)');
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities =>
      [recalls, recallGtins, syncState, recallsDate, recallGtinsGtin];
}

typedef $$RecallsTableCreateCompanionBuilder = RecallsCompanion Function({
  Value<int> id,
  Value<DateTime?> datePublication,
  Value<String?> categorie,
  Value<String?> marque,
  required String raw,
});
typedef $$RecallsTableUpdateCompanionBuilder = RecallsCompanion Function({
  Value<int> id,
  Value<DateTime?> datePublication,
  Value<String?> categorie,
  Value<String?> marque,
  Value<String> raw,
});

class $$RecallsTableFilterComposer
    extends Composer<_$AppDatabase, $RecallsTable> {
  $$RecallsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get datePublication => $composableBuilder(
      column: $table.datePublication,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get categorie => $composableBuilder(
      column: $table.categorie, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get marque => $composableBuilder(
      column: $table.marque, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get raw => $composableBuilder(
      column: $table.raw, builder: (column) => ColumnFilters(column));
}

class $$RecallsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecallsTable> {
  $$RecallsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get datePublication => $composableBuilder(
      column: $table.datePublication,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get categorie => $composableBuilder(
      column: $table.categorie, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get marque => $composableBuilder(
      column: $table.marque, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get raw => $composableBuilder(
      column: $table.raw, builder: (column) => ColumnOrderings(column));
}

class $$RecallsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecallsTable> {
  $$RecallsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get datePublication => $composableBuilder(
      column: $table.datePublication, builder: (column) => column);

  GeneratedColumn<String> get categorie =>
      $composableBuilder(column: $table.categorie, builder: (column) => column);

  GeneratedColumn<String> get marque =>
      $composableBuilder(column: $table.marque, builder: (column) => column);

  GeneratedColumn<String> get raw =>
      $composableBuilder(column: $table.raw, builder: (column) => column);
}

class $$RecallsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RecallsTable,
    Recall,
    $$RecallsTableFilterComposer,
    $$RecallsTableOrderingComposer,
    $$RecallsTableAnnotationComposer,
    $$RecallsTableCreateCompanionBuilder,
    $$RecallsTableUpdateCompanionBuilder,
    (Recall, BaseReferences<_$AppDatabase, $RecallsTable, Recall>),
    Recall,
    PrefetchHooks Function()> {
  $$RecallsTableTableManager(_$AppDatabase db, $RecallsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecallsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecallsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecallsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<DateTime?> datePublication = const Value.absent(),
            Value<String?> categorie = const Value.absent(),
            Value<String?> marque = const Value.absent(),
            Value<String> raw = const Value.absent(),
          }) =>
              RecallsCompanion(
            id: id,
            datePublication: datePublication,
            categorie: categorie,
            marque: marque,
            raw: raw,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<DateTime?> datePublication = const Value.absent(),
            Value<String?> categorie = const Value.absent(),
            Value<String?> marque = const Value.absent(),
            required String raw,
          }) =>
              RecallsCompanion.insert(
            id: id,
            datePublication: datePublication,
            categorie: categorie,
            marque: marque,
            raw: raw,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$RecallsTable, Recall>(table),
                    BaseReferences<_$AppDatabase, $RecallsTable, Recall>(
                        db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RecallsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RecallsTable,
    Recall,
    $$RecallsTableFilterComposer,
    $$RecallsTableOrderingComposer,
    $$RecallsTableAnnotationComposer,
    $$RecallsTableCreateCompanionBuilder,
    $$RecallsTableUpdateCompanionBuilder,
    (Recall, BaseReferences<_$AppDatabase, $RecallsTable, Recall>),
    Recall,
    PrefetchHooks Function()>;
typedef $$RecallGtinsTableCreateCompanionBuilder = RecallGtinsCompanion
    Function({
  required String gtin,
  required int recallId,
  Value<int> rowid,
});
typedef $$RecallGtinsTableUpdateCompanionBuilder = RecallGtinsCompanion
    Function({
  Value<String> gtin,
  Value<int> recallId,
  Value<int> rowid,
});

class $$RecallGtinsTableFilterComposer
    extends Composer<_$AppDatabase, $RecallGtinsTable> {
  $$RecallGtinsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get gtin => $composableBuilder(
      column: $table.gtin, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get recallId => $composableBuilder(
      column: $table.recallId, builder: (column) => ColumnFilters(column));
}

class $$RecallGtinsTableOrderingComposer
    extends Composer<_$AppDatabase, $RecallGtinsTable> {
  $$RecallGtinsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get gtin => $composableBuilder(
      column: $table.gtin, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get recallId => $composableBuilder(
      column: $table.recallId, builder: (column) => ColumnOrderings(column));
}

class $$RecallGtinsTableAnnotationComposer
    extends Composer<_$AppDatabase, $RecallGtinsTable> {
  $$RecallGtinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get gtin =>
      $composableBuilder(column: $table.gtin, builder: (column) => column);

  GeneratedColumn<int> get recallId =>
      $composableBuilder(column: $table.recallId, builder: (column) => column);
}

class $$RecallGtinsTableTableManager extends RootTableManager<
    _$AppDatabase,
    $RecallGtinsTable,
    RecallGtin,
    $$RecallGtinsTableFilterComposer,
    $$RecallGtinsTableOrderingComposer,
    $$RecallGtinsTableAnnotationComposer,
    $$RecallGtinsTableCreateCompanionBuilder,
    $$RecallGtinsTableUpdateCompanionBuilder,
    (RecallGtin, BaseReferences<_$AppDatabase, $RecallGtinsTable, RecallGtin>),
    RecallGtin,
    PrefetchHooks Function()> {
  $$RecallGtinsTableTableManager(_$AppDatabase db, $RecallGtinsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecallGtinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecallGtinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecallGtinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> gtin = const Value.absent(),
            Value<int> recallId = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RecallGtinsCompanion(
            gtin: gtin,
            recallId: recallId,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String gtin,
            required int recallId,
            Value<int> rowid = const Value.absent(),
          }) =>
              RecallGtinsCompanion.insert(
            gtin: gtin,
            recallId: recallId,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$RecallGtinsTable, RecallGtin>(table),
                    BaseReferences<_$AppDatabase, $RecallGtinsTable,
                        RecallGtin>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$RecallGtinsTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $RecallGtinsTable,
    RecallGtin,
    $$RecallGtinsTableFilterComposer,
    $$RecallGtinsTableOrderingComposer,
    $$RecallGtinsTableAnnotationComposer,
    $$RecallGtinsTableCreateCompanionBuilder,
    $$RecallGtinsTableUpdateCompanionBuilder,
    (RecallGtin, BaseReferences<_$AppDatabase, $RecallGtinsTable, RecallGtin>),
    RecallGtin,
    PrefetchHooks Function()>;
typedef $$SyncStateTableCreateCompanionBuilder = SyncStateCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SyncStateTableUpdateCompanionBuilder = SyncStateCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncStateTableFilterComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SyncStateTableOrderingComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SyncStateTableAnnotationComposer
    extends Composer<_$AppDatabase, $SyncStateTable> {
  $$SyncStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncStateTableTableManager extends RootTableManager<
    _$AppDatabase,
    $SyncStateTable,
    SyncStateData,
    $$SyncStateTableFilterComposer,
    $$SyncStateTableOrderingComposer,
    $$SyncStateTableAnnotationComposer,
    $$SyncStateTableCreateCompanionBuilder,
    $$SyncStateTableUpdateCompanionBuilder,
    (
      SyncStateData,
      BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateData>
    ),
    SyncStateData,
    PrefetchHooks Function()> {
  $$SyncStateTableTableManager(_$AppDatabase db, $SyncStateTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncStateCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncStateCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable<$SyncStateTable, SyncStateData>(table),
                    BaseReferences<_$AppDatabase, $SyncStateTable,
                        SyncStateData>(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncStateTableProcessedTableManager = ProcessedTableManager<
    _$AppDatabase,
    $SyncStateTable,
    SyncStateData,
    $$SyncStateTableFilterComposer,
    $$SyncStateTableOrderingComposer,
    $$SyncStateTableAnnotationComposer,
    $$SyncStateTableCreateCompanionBuilder,
    $$SyncStateTableUpdateCompanionBuilder,
    (
      SyncStateData,
      BaseReferences<_$AppDatabase, $SyncStateTable, SyncStateData>
    ),
    SyncStateData,
    PrefetchHooks Function()>;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$RecallsTableTableManager get recalls =>
      $$RecallsTableTableManager(_db, _db.recalls);
  $$RecallGtinsTableTableManager get recallGtins =>
      $$RecallGtinsTableTableManager(_db, _db.recallGtins);
  $$SyncStateTableTableManager get syncState =>
      $$SyncStateTableTableManager(_db, _db.syncState);
}
