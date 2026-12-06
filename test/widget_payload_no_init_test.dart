// Volontairement sans initialisation de la locale : reproduit l'isolate Workmanager (CR-01).
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/data/app_database.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/widget_payload.dart';
import 'package:vigiconso/utils/intl_init.dart';
import 'package:vigiconso/utils/sync_date_format.dart';

import 'helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late LocalRappelStore store;

  setUp(() {
    db = newTestDatabase();
    store = LocalRappelStore(db);
  });
  tearDown(() => db.close());

  // Déclaré en premier : l'appel interne de absolute est la première
  // initialisation de l'isolate.
  test('SyncDateFormat.absolute fonctionne sans initialisation', () {
    expect(SyncDateFormat.absolute(DateTime(2026, 12, 2, 14, 30)),
        '2 déc. à 14:30');
  });

  test('WidgetPayload.build en français sans initialisation', () async {
    await store.replaceSnapshot(
      records: [
        {
          'id': 2,
          'date_publication': '2026-12-03',
          'libelle': 'Récent',
          'categorie_produit': 'Automobiles'
        },
      ],
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 4, 13, 30),
    );
    final m = (await WidgetPayload.build(store)).toPrefs();
    expect(m['date_pub'], '3 déc. 2026');
    expect(m['synced_at'], startsWith('données du '));
    expect(m['synced_at'], contains('déc.'));
  });

  test('ensureFrDateFormatting est idempotent', () async {
    await ensureFrDateFormatting();
    await ensureFrDateFormatting();
    expect(DateFormat('d MMM', 'fr_FR').format(DateTime(2026, 12, 2)),
        '2 déc.');
  });
}
