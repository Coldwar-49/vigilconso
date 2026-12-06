import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:drift/drift.dart' show Value;
import 'package:vigiconso/data/app_database.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/widget_payload.dart';

import 'helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late LocalRappelStore store;

  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() {
    db = newTestDatabase();
    store = LocalRappelStore(db);
  });
  tearDown(() => db.close());

  Future<void> seed(List<Map<String, dynamic>> r, [DateTime? at]) =>
      store.replaceSnapshot(
        records: r,
        gtinsByRecallId: const {},
        syncedAtUtc: at ?? DateTime.utc(2026, 12, 4, 13, 30),
      );

  test('choisit le plus récent toutes catégories', () async {
    await seed([
      {'id': 1, 'date_publication': '2026-11-20', 'libelle': 'Vieux', 'categorie_produit': 'Alimentation'},
      {'id': 2, 'date_publication': '2026-12-03', 'libelle': 'Récent', 'categorie_produit': 'Automobiles'},
    ]);
    final p = await WidgetPayload.build(store);
    expect(p.isEmpty, isFalse);
    final m = p.toPrefs();
    expect(m['rappel_id'], '2');
    expect(m['titre'], 'Récent');
    expect(m['categorie'], 'Automobiles');
    expect(m['date_pub'], '3 déc. 2026');
    expect(m['synced_at'], startsWith('données du '));
  });

  test('repli du titre', () async {
    await seed([
      {'id': 1, 'date_publication': '2026-12-03', 'libelle': '  ', 'libelle_produit': 'Alt'},
    ]);
    expect((await WidgetPayload.build(store)).titre, 'Alt');
    await seed([
      {'id': 1, 'date_publication': '2026-12-03'},
    ]);
    expect((await WidgetPayload.build(store)).titre, 'Produit sans nom');
  });

  test('base vide', () async {
    final p = await WidgetPayload.build(store);
    expect(p.isEmpty, isTrue);
    expect(p.toPrefs(), {
      'rappel_id': '',
      'titre': '',
      'categorie': '',
      'date_pub': '',
      'synced_at': '',
    });
  });

  test('lastSuccessAt null -> synced_at vide', () async {
    await db.into(db.recalls).insert(RecallsCompanion.insert(
        id: const Value(5), raw: '{"id":5,"date_publication":"2026-12-03","libelle":"X"}'));
    final p = await WidgetPayload.build(store);
    expect(p.rappelId, 5);
    expect(p.syncedAt, '');
  });
}
