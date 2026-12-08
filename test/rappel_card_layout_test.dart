// Géométrie commune des cartes de rappel (09-02, D-01).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/pump_themed.dart';

final _now = DateTime(2026, 12, 7);

const Map<String, dynamic> _yaourt = {
  'libelle': 'Yaourt nature',
  'marque_produit': 'Danone',
  'categorie_produit': 'alimentation',
  'risques_encourus': 'Listeria',
  'date_publication': '2026-12-05',
};

Future<void> _pumpCard(
  WidgetTester tester,
  Map<String, dynamic> rappel, {
  bool isRead = false,
  VoidCallback? onTap,
  Widget? trailing,
  Brightness brightness = Brightness.light,
  double textScale = 1.0,
  double width = 360,
}) async {
  await pumpThemed(
    tester,
    ProviderScope(
      overrides: offlineTestOverrides(),
      child: SingleChildScrollView(
        child: RappelCard(
          rappel: rappel,
          isRead: isRead,
          onTap: onTap ?? () {},
          trailing: trailing,
          now: _now,
        ),
      ),
    ),
    brightness: brightness,
    textScale: textScale,
    width: width,
  );
}

String? _semanticLabel(WidgetTester tester) =>
    tester.widget<AppCard>(find.byType(AppCard)).semanticLabel;

void main() {
  group('RappelCard', () {
    testWidgets('non lue : badges, catégorie, marque, date et risque',
        (tester) async {
      await _pumpCard(tester, _yaourt);

      for (final text in [
        'NON LU',
        'NOUVEAU',
        'Alimentation',
        'Yaourt nature',
        'Danone',
        '05/12/2026',
        'Listeria',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.textContaining('il y a'), findsNothing);
      expect(
          _semanticLabel(tester),
          'Yaourt nature, Danone, 05/12/2026, Alimentation, '
          'danger : Listeria, nouveau, non lu');
    });

    testWidgets('long danger entier à 320 px et 200 %', (tester) async {
      final long = ('risque chimique, ' * 12).substring(0, 199);
      await _pumpCard(tester, {..._yaourt, 'risques_encourus': long},
          width: 320, textScale: 2);

      expect(tester.widget<Text>(find.text(long)).maxLines, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('vignette de 80 x 80 à gauche du titre', (tester) async {
      await _pumpCard(tester, _yaourt);

      final thumb = find.byType(ClipRRect);
      expect(tester.getSize(thumb), const Size(80, 80));
      expect(tester.getTopLeft(thumb).dx,
          lessThan(tester.getTopLeft(find.text('Yaourt nature')).dx));
    });

    testWidgets('lue : ni badge NON LU ni « non lu »', (tester) async {
      await _pumpCard(tester, _yaourt, isRead: true);

      expect(find.text('NON LU'), findsNothing);
      expect(
          _semanticLabel(tester),
          'Yaourt nature, Danone, 05/12/2026, Alimentation, '
          'danger : Listeria, nouveau');
    });

    testWidgets('ancienne et date illisible : pas de NOUVEAU', (tester) async {
      await _pumpCard(
          tester, {..._yaourt, 'date_publication': '2026-11-20'});
      expect(find.text('20/11/2026'), findsOneWidget);
      expect(find.text('NOUVEAU'), findsNothing);

      await _pumpCard(tester, {..._yaourt, 'date_publication': 'inconnue'});
      expect(find.text('inconnue'), findsNothing);
      expect(find.text('NOUVEAU'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('action à droite en 48 x 48, sans déclencher la carte',
        (tester) async {
      var cardTaps = 0;
      var actionTaps = 0;
      await _pumpCard(
        tester,
        _yaourt,
        onTap: () => cardTaps++,
        trailing: IconButton(
          icon: const Icon(Icons.favorite),
          onPressed: () => actionTaps++,
        ),
      );

      final action = find.byType(IconButton);
      expect(tester.getSize(action), const Size(48, 48));
      expect(tester.getTopLeft(action).dx,
          greaterThan(tester.getTopRight(find.text('Yaourt nature')).dx));

      await tester.tap(action);
      await tester.pump();
      expect(actionTaps, 1);
      expect(cardTaps, 0);
    });

    testWidgets('sans image : icône seule avec libellé sémantique',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpCard(tester, _yaourt);

      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
      expect(find.text('Image indisponible'), findsNothing);
      expect(find.bySemanticsLabel(RegExp('Image indisponible')),
          findsOneWidget);
      semantics.dispose();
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
            'categorie_produit': 'Catégorie très longue ' * 4,
            'risques_encourus': 'Risque très long ' * 8,
          },
          trailing: IconButton(
              icon: const Icon(Icons.favorite), onPressed: () {}),
          brightness: brightness,
          textScale: 2.0,
          width: 320,
        );

        expect(tester.takeException(), isNull);
      });
    }
  });

  group('RappelCardShimmer', () {
    testWidgets('vignette de 80 à gauche des barres de texte', (tester) async {
      await pumpThemed(tester, const RappelCardShimmer());

      final boxes = find.byType(ShimmerBox);
      expect(boxes, findsNWidgets(4));
      expect(tester.getSize(boxes.first), const Size(80, 80));
      for (var i = 1; i < 4; i++) {
        expect(tester.getTopLeft(boxes.at(i)).dx,
            greaterThan(tester.getTopRight(boxes.first).dx));
      }
    });

    testWidgets('l’effet porte sur le contenu, pas sur la carte',
        (tester) async {
      await pumpThemed(tester, const RappelCardShimmer());

      expect(
          find.descendant(
              of: find.byType(AppCard),
              matching: find.byType(ShimmerLoading)),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(ShimmerLoading),
              matching: find.byType(AppCard)),
          findsNothing);
    });

    testWidgets('320 px et texte à 200 % sans débordement', (tester) async {
      await pumpThemed(tester, const RappelCardShimmer(),
          textScale: 2.0, width: 320);

      expect(tester.takeException(), isNull);
    });
  });
}
