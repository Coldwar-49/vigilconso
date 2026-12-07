// Blocs de présentation de l'accueil (08-04).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/pump_themed.dart';

final _now = DateTime(2026, 12, 7);

const Map<String, dynamic> _yaourt = {
  'libelle': 'Yaourt nature',
  'marque_produit': 'Danone',
  'date_publication': '2026-12-05',
};

Future<void> _pumpCard(
  WidgetTester tester,
  Map<String, dynamic> rappel, {
  VoidCallback? onTap,
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  double width = 360,
}) async {
  await pumpThemed(
    tester,
    ProviderScope(
      overrides: offlineTestOverrides(),
      child: LatestAlertCard(rappel: rappel, onTap: onTap ?? () {}, now: _now),
    ),
    brightness: brightness,
    textScale: textScale,
    width: width,
  );
}

void main() {
  group('LatestAlertCard', () {
    testWidgets('affiche titre, marque, date et NOUVEAU', (tester) async {
      await _pumpCard(tester, _yaourt);

      expect(find.text('Yaourt nature'), findsOneWidget);
      expect(find.text('Danone'), findsOneWidget);
      expect(find.text('05/12/2026'), findsOneWidget);
      expect(find.text('NOUVEAU'), findsOneWidget);
    });

    testWidgets('pas de NOUVEAU au-delà de 7 jours', (tester) async {
      await _pumpCard(tester, {..._yaourt, 'date_publication': '2026-11-20'});

      expect(find.text('20/11/2026'), findsOneWidget);
      expect(find.text('NOUVEAU'), findsNothing);
    });

    testWidgets('sans nom ni marque : repli et aucune ligne de marque',
        (tester) async {
      await _pumpCard(tester, {'marque_produit': ''});

      expect(find.text('Produit sans nom'), findsOneWidget);
      // Seul le titre reste : ni marque, ni date, ni badge.
      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets('sans image : icône seule avec libellé sémantique',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpCard(tester, _yaourt);

      expect(
          find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
      expect(find.text('Image indisponible'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Image indisponible')),
          findsOneWidget);
      semantics.dispose();
    });

    testWidgets('toucher la carte appelle onTap une fois', (tester) async {
      var taps = 0;
      await _pumpCard(tester, _yaourt, onTap: () => taps++);

      await tester.tap(find.byType(LatestAlertCard));
      await tester.pump();

      expect(taps, 1);
    });

    for (final brightness in Brightness.values) {
      testWidgets('320 px et texte à 200 % sans débordement (${brightness.name})',
          (tester) async {
        await _pumpCard(
          tester,
          {
            ..._yaourt,
            'libelle': 'Yaourt ' * 18,
            'marque_produit': 'Marque très longue ' * 4,
            'liens_vers_les_images': 'https://example.com/a.jpg',
          },
          brightness: brightness,
          textScale: 2.0,
          width: 320,
        );
        await tester.pump(const Duration(milliseconds: 100));

        expect(tester.takeException(), isNull);
        // L'image distante peut être encore en chargement : on mesure le cadre.
        final thumb = find.descendant(
          of: find.byType(LatestAlertCard),
          matching: find.byType(ClipRRect),
        );
        expect(tester.getSize(thumb), const Size(80, 80));
      });
    }
  });
}
