// Deux fiches de même libellé : lire l'une ne doit pas masquer l'autre.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/services/read_status_service.dart';

import 'helpers/test_database.dart';

Map<String, dynamic> _merguez(int id, String numero) => {
      'id': id,
      'numero_fiche': numero,
      'libelle': 'merguez',
      'marque_produit': 'Marque$id',
      'date_publication': '2026-11-20',
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final first = _merguez(1, '2026-11-0001');
  final second = _merguez(2, '2026-11-0002');

  test('seule la fiche ouverte est lue, pour tous les lecteurs', () async {
    SharedPreferences.setMockInitialValues({});
    await ReadStatusService.markAsRead(ReadStatusService.getRappelId(first));
    final readIds = await ReadStatusService.getReadIds();

    expect(await ReadStatusService.getUnreadCount([first, second]), 1);
    expect(
        countUnread([first, second].map(Rappel.fromJson).toList(), readIds), 1);
    expect(SearchScreen.applyReadFilter('unread', [first, second], readIds),
        [second]);
    expect(SearchScreen.applyReadFilter('read', [first, second], readIds),
        [first]);
  });

  test('même identifiant depuis la base locale et le modèle', () async {
    // La base locale sert le lien du widget d'écran d'accueil.
    final db = newTestDatabase();
    addTearDown(db.close);
    final store = LocalRappelStore(db);
    await store.replaceSnapshot(
      records: [first],
      gtinsByRecallId: const {},
      syncedAtUtc: DateTime.utc(2026, 12, 1),
    );
    final stored = (await store.findById(1))!;

    expect(ReadStatusService.getRappelId(stored), '2026-11-0001');
    expect(ReadStatusService.getRappelId(Rappel.fromJson(stored).toJson()),
        '2026-11-0001');
  });

  test('une ancienne marque par libellé est conservée mais ne masque plus',
      () async {
    SharedPreferences.setMockInitialValues({
      'read_rappels': ['merguez'],
    });

    expect(await ReadStatusService.getUnreadCount([first, second]), 2);
    await ReadStatusService.markAsRead(ReadStatusService.getRappelId(first));
    expect(await ReadStatusService.getReadIds(), {'merguez', '2026-11-0001'});
  });
}
