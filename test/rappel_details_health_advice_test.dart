// Préconisations sanitaires (09.1 WR-03) : affichées en entier dans les
// consignes de sécurité, séparées sur « | » seulement.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';

import 'helpers/offline_overrides.dart';

const _title = 'Préconisations sanitaires :';
const _missing = 'Information non disponible';

Future<void> _open(WidgetTester tester, Map<String, dynamic> fields) async {
  await tester.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(),
    child: MaterialApp(
      home: RappelDetailsPage(rappel: <String, dynamic>{
        'id': 1,
        'libelle': 'Produit',
        'risques_encourus': 'listeria',
        ...fields,
      }),
    ),
  ));
  await tester.pumpAndSettle();
}

Finder _inSafetyCard(String text) => find.descendant(
      of: find.ancestor(
          of: find.text('Consignes de sécurité'),
          matching: find.byType(AppCard)),
      matching: find.text(text),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('chaque préconisation en entier, virgules comprises',
      (tester) async {
    final long = 'consulter un médecin, sans délai. ${'a ' * 600}fin';
    await _open(tester, {
      'conduites_a_tenir_par_le_consommateur': 'ne plus consommer',
      'preconisations_sanitaires': '$long|surveiller la fièvre',
    });

    expect(_inSafetyCard('Ne plus consommer'), findsOneWidget);
    expect(_inSafetyCard(_title), findsOneWidget);
    expect(_inSafetyCard('C${long.substring(1)}'), findsOneWidget);
    expect(_inSafetyCard('Surveiller la fièvre'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('« ¤ » : saut de ligne, aucun texte perdu', (tester) async {
    await _open(tester, {
      'preconisations_sanitaires':
          '¤consulter un médecin.¤Précisez la date.¤¤Gardez l\'emballage.¤',
    });

    expect(
        _inSafetyCard('Consulter un médecin.\nPrécisez la date.\n\n'
            'Gardez l\'emballage.'),
        findsOneWidget);
    expect(find.textContaining('¤'), findsNothing);
  });

  testWidgets('affichées même sans conduite à tenir', (tester) async {
    await _open(tester, {'preconisations_sanitaires': 'voir un médecin'});

    expect(_inSafetyCard('Voir un médecin'), findsOneWidget);
    expect(_inSafetyCard(_missing), findsNothing);
  });

  testWidgets('sans préconisation : pas d\'intertitre', (tester) async {
    await _open(tester, {});

    expect(find.text(_title), findsNothing);
    expect(_inSafetyCard(_missing), findsOneWidget);
  });
}
