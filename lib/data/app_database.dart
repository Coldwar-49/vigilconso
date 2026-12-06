import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

/// Rappels des 30 derniers jours. `raw` contient l'enregistrement API complet.
@TableIndex(name: 'recalls_date', columns: {#datePublication})
class Recalls extends Table {
  IntColumn get id => integer()();
  DateTimeColumn get datePublication => dateTime().nullable()();
  TextColumn get categorie => text().nullable()();
  TextColumn get marque => text().nullable()();
  TextColumn get raw => text()();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'recall_gtins_gtin', columns: {#gtin})
class RecallGtins extends Table {
  @override
  String get tableName => 'recall_gtins';

  TextColumn get gtin => text()();
  IntColumn get recallId => integer()();

  @override
  Set<Column> get primaryKey => {gtin, recallId};
}

class SyncState extends Table {
  @override
  String get tableName => 'sync_state';

  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

@DriftDatabase(tables: [Recalls, RecallGtins, SyncState])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? openConnection());

  @override
  int get schemaVersion => 1;

  Future<String?> readState(String key) async {
    final row = await (select(syncState)..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return row?.value;
  }

  Future<void> writeState(String key, String value) {
    return into(syncState).insertOnConflictUpdate(
      SyncStateData(key: key, value: value),
    );
  }
}

QueryExecutor openConnection() => driftDatabase(
      name: 'vigilconso',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
        setup: _pragmas,
      ),
      // URI relatives : le base href est /vigilconso/.
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );

void _pragmas(dynamic db) {
  db.execute('PRAGMA journal_mode=WAL;');
  db.execute('PRAGMA busy_timeout=5000;');
}
