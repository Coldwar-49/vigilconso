// Refonte de la fiche détail (09-06) : ordre des blocs D-03, couleur du risque
// D-04, rangées d'information, AppBar, barre d'actions et plein écran.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/widgets/offline_image.dart';

import 'helpers/offline_overrides.dart';

const _title = 'Fromage au lait cru';

Map<String, dynamic> _full() => {
      'id': 7,
      'libelle': _title,
      'marque_produit': 'MarqueTest',
      'modeles_ou_references': 'REF-7',
      'risques_encourus': 'Risque grave | Listeria',
      'motif_rappel': 'Présence de Listeria',
      'description_complementaire_risque': 'Fièvre possible',
      'conduites_a_tenir_par_le_consommateur': 'ne plus consommer|rapporter',
      'categorie_produit': 'alimentation',
      'sous_categorie_produit': 'lait',
      'temperature_conservation': 'Au frais',
      'conditionnements': 'Sachet de 200 g',
      'identification_produits': [
        r'3459860005460$26334074$date limite de consommation$2027-01-29$',
        r'$tous les lots$non concerné$$',
      ],
      'date_publication': '2026-01-15',
      'date_debut_commercialisation': '2025-12-01',
      'distributeurs': 'EnseigneTest',
      'numero_contact': '0800 000 000',
      'modalites_de_compensation': 'Remboursement',
    };

Future<void> _open(WidgetTester tester, Map<String, dynamic> rappel,
    {Size size = const Size(400, 5000),
    SyncStatus status = const SyncStatus(),
    bool settle = true}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: offlineTestOverrides(initial: status),
    child: MaterialApp(
      theme: AppTheme.light,
      home: RappelDetailsPage(rappel: rappel),
    ),
  ));
  // Une image en cours de chargement anime sans fin : pas de pumpAndSettle.
  settle ? await tester.pumpAndSettle() : await tester.pump();
}

Finder _inBody(String text) => find.descendant(
    of: find.byType(SingleChildScrollView), matching: find.text(text));

double _dy(WidgetTester tester, String text) =>
    tester.getTopLeft(_inBody(text)).dy;

Rect _card(WidgetTester tester, String title) => tester.getRect(
    find.ancestor(of: _inBody(title), matching: find.byType(AppCard)));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('les blocs suivent l\'ordre D-03', (tester) async {
    await _open(tester, _full());
    final dys = [
      _title,
      'Risque identifié',
      'Consignes de sécurité',
      'Informations produit',
      'Lots concernés',
      'Dates clés',
      'Distributeurs',
      'Informations complémentaires',
    ].map((t) => _dy(tester, t)).toList();
    expect(dys, [...dys]..sort());
    expect(dys.toSet(), hasLength(dys.length));
  });

  testWidgets('marque et référence sont dans le bloc titre', (tester) async {
    await _open(tester, _full());
    final risk = _dy(tester, 'Risque identifié');
    for (final label in ['Marque :', 'Référence :']) {
      expect(_dy(tester, label), greaterThan(_dy(tester, _title)));
      expect(_dy(tester, label), lessThan(risk));
    }
  });

  testWidgets('le motif du rappel est dans le bloc risque', (tester) async {
    await _open(tester, _full());
    final motif = _dy(tester, 'Motif du rappel :');
    expect(motif, greaterThan(_dy(tester, 'Risque identifié')));
    expect(motif, lessThan(_dy(tester, 'Consignes de sécurité')));
    expect(_inBody('Fièvre possible'), findsOneWidget);
  });

  testWidgets('un RiskBadge par risque et chaque consigne affichée',
      (tester) async {
    await _open(tester, _full());
    expect(find.byType(RiskBadge), findsNWidgets(2));
    expect(_inBody('Ne plus consommer'), findsOneWidget);
    expect(_inBody('Rapporter'), findsOneWidget);
    expect(_inBody('EnseigneTest'), findsOneWidget);
  });

  testWidgets('aucun rouge, badge de danger compris', (tester) async {
    await _open(tester, _full());
    final cs = AppTheme.light.colorScheme;
    final red = [cs.error, RiskColors.light.grave];
    for (final w in tester.allWidgets) {
      if (w is Text) {
        expect(red, isNot(contains(w.style?.color)), reason: w.data);
      }
      if (w is Icon) {
        expect(red, isNot(contains(w.color)), reason: '${w.icon}');
      }
      if (w is AppCard) {
        final opaque = w.color?.withValues(alpha: 1);
        expect(opaque, isNot(cs.errorContainer));
        expect(opaque, isNot(cs.tertiaryContainer));
      }
    }
  });

  testWidgets('pas de ligne en double ni de ligne morte', (tester) async {
    await _open(tester, _full());
    expect(find.text('Date commercialisation :'), findsNothing);
    expect(find.text('Début de commercialisation :'), findsOneWidget);
    expect(find.textContaining('DDM'), findsNothing);
  });

  testWidgets('lots : chaque ligne avec son libellé, un Divider entre produits',
      (tester) async {
    await _open(tester, _full());
    final card = find.ancestor(
        of: _inBody('Lots concernés'), matching: find.byType(AppCard));
    for (final text in [
      'Code-barres :',
      '3459860005460',
      '26334074',
      'Date limite de consommation :',
      '29/01/2027',
      'tous les lots',
    ]) {
      expect(find.descendant(of: card, matching: find.text(text)),
          findsOneWidget,
          reason: text);
    }
    expect(find.descendant(of: card, matching: find.text('Lot :')),
        findsNWidgets(2));
    // Un Divider sous le titre, un entre les deux produits.
    expect(find.descendant(of: card, matching: find.byType(Divider)),
        findsNWidgets(2));
  });

  testWidgets('le conditionnement est dans les informations produit',
      (tester) async {
    await _open(tester, _full());
    final card = find.ancestor(
        of: _inBody('Informations produit'), matching: find.byType(AppCard));
    for (final text in ['Conditionnement :', 'Sachet de 200 g']) {
      expect(find.descendant(of: card, matching: find.text(text)),
          findsOneWidget);
    }
  });

  testWidgets('sans conditionnement : pas de ligne', (tester) async {
    await _open(tester, _full()..['conditionnements'] = '  ');
    expect(find.text('Conditionnement :'), findsNothing);
  });

  testWidgets('360 px : un élément de 1 000 caractères sur plusieurs lignes',
      (tester) async {
    final lot = List.filled(100, 'LOT-12345').join('\n');
    await _open(
      tester,
      _full()..['identification_produits'] = ['\$$lot\$\$\$'],
      size: const Size(360, 640),
    );
    expect(tester.takeException(), isNull);
    expect(_inBody(lot), findsOneWidget);
  });

  testWidgets('le libellé est au-dessus de sa valeur', (tester) async {
    await _open(tester, _full());
    final label = tester.getTopLeft(_inBody('Publié :'));
    final value = tester.getTopLeft(_inBody('2026-01-15'));
    expect(label.dy, lessThan(value.dy));
    expect(label.dx, value.dx);
  });

  testWidgets('sans lots : pas de double écart', (tester) async {
    await _open(tester, _full()..remove('identification_produits'));
    expect(find.text('Lots concernés'), findsNothing);
    final standard = _card(tester, 'Informations produit').top -
        _card(tester, 'Consignes de sécurité').bottom;
    final gap = _card(tester, 'Dates clés').top -
        _card(tester, 'Informations produit').bottom;
    expect(gap, standard);
  });

  for (final width in [320.0, 360.0]) {
    testWidgets('map vide et minimale sans exception (${width.toInt()} px)',
        (tester) async {
      await _open(tester, <String, dynamic>{}, size: Size(width, 640));
      expect(tester.takeException(), isNull);
      expect(find.text('Information non disponible'), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
      await _open(tester, {'libelle': 'Seul'}, size: Size(width, 640));
      expect(tester.takeException(), isNull);
    });
  }

  Finder inAppBar(Finder f) =>
      find.descendant(of: find.byType(AppBar), matching: f);

  testWidgets('AppBar : titre fixe, favori et suivi, sans partage',
      (tester) async {
    await _open(tester, _full());
    expect(inAppBar(find.text('Détail du rappel')), findsOneWidget);
    expect(inAppBar(find.byTooltip('Ajouter aux favoris')), findsOneWidget);
    expect(inAppBar(find.byTooltip('Suivre cette marque')), findsOneWidget);
    expect(inAppBar(find.byTooltip('Partager')), findsNothing);
  });

  testWidgets('barre basse : un seul partage et un seul bouton plein',
      (tester) async {
    await _open(tester, _full());
    expect(find.byTooltip('Partager'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('Fiche officielle'), findsOneWidget);
    expect(find.byTooltip('Affichette PDF'), findsNothing);
  });

  testWidgets('barre basse : affichette PDF si disponible, mention hors ligne',
      (tester) async {
    await _open(
      tester,
      _full()..['lien_vers_affichette_pdf'] = 'https://example.org/a.pdf',
      status: const SyncStatus(offline: true),
    );
    expect(find.byTooltip('Affichette PDF'), findsOneWidget);
    expect(find.text('Liens disponibles avec une connexion'), findsOneWidget);
  });

  testWidgets('plein écran : « Fermer » de 48 dp sous la barre d\'état',
      (tester) async {
    tester.view.padding = const FakeViewPadding(top: 32);
    await _open(
      tester,
      _full()..['liens_vers_les_images'] = 'https://img.example/a.jpg',
      size: const Size(400, 800),
      settle: false,
    );
    await tester.tap(find.byType(OfflineImage));
    await tester.pump();

    final close = find.byTooltip('Fermer');
    expect(close, findsOneWidget);
    final rect = tester.getRect(close);
    expect(rect.width, greaterThanOrEqualTo(48));
    expect(rect.height, greaterThanOrEqualTo(48));
    expect(rect.top, greaterThanOrEqualTo(32));

    await tester.tap(close);
    await tester.pump();
    expect(find.text('Détail du rappel'), findsOneWidget);
    expect(close, findsNothing);
  });
}
