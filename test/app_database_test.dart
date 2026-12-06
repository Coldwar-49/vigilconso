import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;

import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/data/app_database.dart';

import 'helpers/test_database.dart';

void main() {
  test('schéma : version et tables', () async {
    final db = newTestDatabase();
    addTearDown(db.close);
    expect(db.schemaVersion, 1);
    final names = db.allTables.map((t) => t.actualTableName).toList();
    expect(names, containsAll(['recalls', 'recall_gtins', 'sync_state']));
  });

  test('sync_state aller-retour', () async {
    final db = newTestDatabase();
    addTearDown(db.close);
    await db.writeState('k', 'v');
    expect(await db.readState('k'), 'v');
    await db.writeState('k', 'w');
    expect(await db.readState('k'), 'w');
    expect(await db.readState('missing'), isNull);
  });

  test('recalls : insertion et relecture du raw', () async {
    final db = newTestDatabase();
    addTearDown(db.close);
    const raw = '{"id":1,"libelle":"é"}';
    await db.into(db.recalls).insert(
          RecallsCompanion.insert(id: const Value(1), raw: raw),
        );
    final rows = await db.select(db.recalls).get();
    expect(rows.single.raw, raw);
  });

  test('baseline de migration commitée', () {
    final f = File('drift_schemas/vigilconso/drift_schema_v1.json');
    expect(f.existsSync(), isTrue);
    expect(jsonDecode(f.readAsStringSync()), isA<Map>());
  });
}
