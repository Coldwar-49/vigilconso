// RappelDetailsPage reçoit son rappel en paramètre (synchrone) : pas d'état
// loading/error propre (A1). États couverts : data complet, données minimales,
// favori initial puis résolu. États hors ligne / images : voir
// favorites_offline_test.dart et rappel_details_widget_test.dart.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/favorites_service.dart';

import 'helpers/offline_overrides.dart';

const _sizes = [Size(800, 600), Size(1280, 720)];

Map<String, dynamic> _full() => {
      'id': 42,
      'libelle': 'Pizza surgelée',
      'marque_produit': 'MarqueTest',
      'motif_du_rappel': 'Présence de corps étrangers',
      'date_publication': '2026-01-15',
      'categorie_produit': 'alimentation',
      'lien_vers_la_fiche_rappel':
          'https://rappel.conso.gouv.fr/fiche-rappel/123/interne',
    };

Future<void> _open(WidgetTester tester, Map<String, dynamic> rappel,
    {Size size = const Size(800, 600)}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(),
    child: MaterialApp(home: RappelDetailsPage(rappel: rappel)),
  ));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final size in _sizes) {
    final w = size.width.toInt();

    testWidgets('data complet : libellé et marque visibles ($w px)',
        (tester) async {
      await _open(tester, _full(), size: size);
      await tester.pumpAndSettle();
      expect(find.textContaining('Pizza surgelée'), findsWidgets);
      expect(find.textContaining('MarqueTest'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('minimal : libellé seul sans exception ($w px)',
        (tester) async {
      await _open(tester, {'libelle': 'Seul le titre'}, size: size);
      await tester.pumpAndSettle();
      expect(find.textContaining('Seul le titre'), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('minimal : map vide sans exception ($w px)', (tester) async {
      await _open(tester, <String, dynamic>{}, size: size);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('favori : non favori au premier frame puis résolu', (tester) async {
    final rappel = _full();
    await FavoritesService.addFavorite(rappel);
    await _open(tester, rappel);
    // Premier frame (pumpWidget seul, sans pump supplémentaire) : _isFavorite vaut encore false.
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNothing);

    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('favori jamais ajouté : reste non favori', (tester) async {
    await _open(tester, _full());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.favorite_border), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
