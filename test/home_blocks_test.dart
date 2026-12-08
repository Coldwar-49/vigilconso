// Blocs de présentation de l'accueil (08-04).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/categories_screen.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/utils/constants.dart';
import 'package:vigiconso/widgets/home/categories_row.dart';
import 'package:vigiconso/widgets/home/category_icons.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/home/notifications_card.dart';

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
      // Comme dans l'accueil, la carte vit dans une page défilante.
      child: SingleChildScrollView(
        child:
            LatestAlertCard(rappel: rappel, onTap: onTap ?? () {}, now: _now),
      ),
    ),
    brightness: brightness,
    textScale: textScale,
    width: width,
  );
}

/// Liste vide sans réseau pour l'écran poussé par la rangée de catégories.
class _EmptyRappelNotifier extends RappelNotifier {
  @override
  Future<List<Rappel>> build() async => const [];

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {}
}

/// Le ProviderScope enveloppe le MaterialApp pour couvrir les pages poussées.
Future<void> _pumpRow(WidgetTester tester) async {
  await tester.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(),
      rappelServiceProvider.overrideWith(_EmptyRappelNotifier.new),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      home: const Scaffold(body: CategoriesRow()),
    ),
  ));
}

/// Démonte l'écran poussé et purge ses minuteries.
Future<void> _drain(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 20));
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));
  setUp(() => SharedPreferences.setMockInitialValues({}));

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

  group('categoryIconFor', () {
    test('associe une icône à chaque catégorie, avec un repli', () {
      expect(categoryIconFor('alimentation'), Icons.fastfood);
      expect(categoryIconFor('bebe_enfant'), Icons.child_care);
      expect(categoryIconFor('inconnue'), Icons.category_outlined);
      for (final key in AppConstants.categories.keys) {
        expect(categoryIconFor(key), isNot(Icons.category_outlined),
            reason: key);
      }
    });
  });

  group('CategoriesRow', () {
    testWidgets('rangée horizontale et lien vers toutes les catégories',
        (tester) async {
      await _pumpRow(tester);

      for (final label in [
        'Catégories',
        'Alimentation',
        'Bébé',
        'Automobile',
        'High-tech',
        'Maison',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.widgetWithText(TextButton, 'Toutes les catégories'),
          findsOneWidget);
      expect(
        find.byWidgetPredicate((w) =>
            w is SingleChildScrollView && w.scrollDirection == Axis.horizontal),
        findsOneWidget,
      );
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets('toucher une catégorie ouvre sa liste', (tester) async {
      await _pumpRow(tester);

      await tester.tap(find.text('Bébé'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final screen =
          tester.widget<RappelListScreen>(find.byType(RappelListScreen));
      expect(screen.categoryKey, 'bebe_enfant');
      expect(screen.categoryTitle, 'Bébé et enfant');
      await _drain(tester);
    });

    testWidgets('le lien ouvre CategoriesScreen', (tester) async {
      await _pumpRow(tester);

      await tester.tap(find.text('Toutes les catégories'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.byType(CategoriesScreen), findsOneWidget);
      await _drain(tester);
    });
  });

  group('NotificationsCard', () {
    testWidgets("propose uniquement l'activation", (tester) async {
      var calls = 0;
      await pumpThemed(
          tester, NotificationsCard(busy: false, onActivate: () => calls++));

      expect(find.text('Alertes instantanées'), findsOneWidget);
      expect(
        find.text('Activez les notifications pour être alerté des nouveaux '
            'rappels de produits.'),
        findsOneWidget,
      );
      expect(find.textContaining('sactiver'), findsNothing);

      await tester.tap(find.text('Activer les notifications'));
      expect(calls, 1);
    });

    testWidgets("pendant l'activation, le bouton est désactivé",
        (tester) async {
      var calls = 0;
      await pumpThemed(
          tester, NotificationsCard(busy: true, onActivate: () => calls++));

      expect(find.text('Activation...'), findsOneWidget);
      await tester.tap(find.text('Activation...'));
      expect(calls, 0);
      final button = tester.widget<ButtonStyleButton>(
          find.byWidgetPredicate((w) => w is ButtonStyleButton));
      expect(button.enabled, isFalse);
    });

    for (final brightness in Brightness.values) {
      testWidgets('320 px et texte à 200 % sans débordement (${brightness.name})',
          (tester) async {
        await pumpThemed(
          tester,
          // Comme dans l'accueil, la carte vit dans une page défilante.
          SingleChildScrollView(
              child: NotificationsCard(busy: false, onActivate: () {})),
          brightness: brightness,
          textScale: 2.0,
          width: 320,
        );

        expect(tester.takeException(), isNull);
      });
    }
  });
}
