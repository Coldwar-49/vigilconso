// Séparation des valeurs RappelConso sur « | » seulement (09.1-01, D-03).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/utils/rappel_values.dart';
import 'package:vigiconso/widgets/rappel_card.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/pump_themed.dart';

const _inertes = 'inertes (verre, métal, plastique, papier, textile…)';

Future<void> _pumpCard(WidgetTester tester, Map<String, dynamic> rappel) =>
    pumpThemed(
      tester,
      ProviderScope(
        overrides: offlineTestOverrides(),
        child: SingleChildScrollView(
          child: RappelCard(rappel: rappel, isRead: true, onTap: () {}),
        ),
      ),
    );

void main() {
  group('splitRappelValues', () {
    test('sépare sur « | » et garde les virgules', () {
      expect(splitRappelValues('inertes (verre, métal)|blessures'),
          ['inertes (verre, métal)', 'blessures']);
    });

    test('rogne chaque partie', () {
      expect(splitRappelValues('asphyxie |étouffement'),
          ['asphyxie', 'étouffement']);
    });

    test('null, vide, séparateur seul et autres types donnent []', () {
      for (final raw in [null, '', '|', 12]) {
        expect(splitRappelValues(raw), isEmpty, reason: '$raw');
      }
    });

    test('accepte une liste', () {
      expect(splitRappelValues(['a, b', ' c ']), ['a, b', 'c']);
    });
  });

  group('buildShareText', () {
    test('format complet, tous les risques, virgules intactes', () {
      expect(
        buildShareText({
          'libelle': 'Compote',
          'marque_produit': 'MarqueTest',
          'risques_encourus': '$_inertes|blessures',
          'lien_vers_la_fiche_rappel': 'https://example.org/f',
        }),
        '🚨 Rappel produit : Compote\n'
        'Marque : MarqueTest\n'
        'Risque : $_inertes · blessures\n'
        '\nFiche officielle :\n'
        'https://example.org/f\n'
        '\nVia VigilConso\n',
      );
    });

    test('sans marque, risque ni lien : lignes absentes', () {
      expect(buildShareText({'risques_encourus': '|'}),
          '🚨 Rappel produit : Produit rappelé\n\nVia VigilConso\n');
    });

    test('marque reprise de nom_marque', () {
      expect(buildShareText({'nom_marque': 'Autre'}),
          contains('Marque : Autre\n'));
    });
  });

  group('RappelCard', () {
    testWidgets('plusieurs risques séparés, sans « | »', (tester) async {
      await _pumpCard(tester,
          {'libelle': 'P', 'risques_encourus': 'choc électrique|incendie'});
      expect(find.text('choc électrique · incendie'), findsOneWidget);
      expect(find.textContaining('|'), findsNothing);
    });

    testWidgets('pas de badge sans risque', (tester) async {
      await _pumpCard(tester, {'libelle': 'P', 'risques_encourus': ' | '});
      expect(find.byType(RiskBadge), findsNothing);
    });
  });

  testWidgets('fiche : un risque à virgules reste une seule phrase',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 5000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      overrides: offlineTestOverrides(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: const RappelDetailsPage(rappel: <String, dynamic>{
          'libelle': 'P',
          'risques_encourus': '$_inertes|blessures',
          'conduites_a_tenir_par_le_consommateur': 'jeter, sans ouvrir',
        }),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(RiskBadge), findsNWidgets(2));
    expect(find.text('Inertes (verre, métal, plastique, papier, textile…)'),
        findsOneWidget);
    expect(find.text('Jeter, sans ouvrir'), findsOneWidget);
  });
}
