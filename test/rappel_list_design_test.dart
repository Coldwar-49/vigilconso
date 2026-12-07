// Phase 09-04 — liste par catégorie au nouveau design.
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/widgets/rappel_card.dart';

import 'helpers/offline_overrides.dart';

class _Notifier extends RappelNotifier {
  _Notifier({this.count = 0, this.fails = false});
  final int count;
  final bool fails;
  final List<bool> forced = [];

  @override
  Future<List<Rappel>> build() async {
    if (fails) throw Exception('boom');
    return [
      for (var i = 1; i <= count; i++)
        Rappel(id: i, libelle: 'Produit $i', marqueProduit: 'Marque'),
    ];
  }

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {
    forced.add(forceRefresh);
  }
}

void _setView(WidgetTester t, Size size) {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

Future<_Notifier> _pumpList(
  WidgetTester t, {
  int count = 0,
  bool fails = false,
  double textScale = 1,
}) async {
  final notifier = _Notifier(count: count, fails: fails);
  await t.pumpWidget(ProviderScope(
    retry: (_, __) => null,
    overrides: [
      ...offlineTestOverrides(),
      rappelServiceProvider.overrideWith(() => notifier),
    ],
    child: MaterialApp(
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: const RappelListScreen(categoryKey: 'all', categoryTitle: 'Cat'),
    ),
  ));
  await t.pumpAndSettle();
  return notifier;
}

Future<void> _pullDown(WidgetTester t, Finder finder) async {
  await t.drag(finder, const Offset(0, 300), kind: PointerDeviceKind.mouse);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR');
    // Sans police chargée, le moteur de test prend 1 em par caractère.
    final loader = FontLoader('Inter');
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      loader.addFont(rootBundle.load('assets/fonts/Inter-$w.ttf'));
    }
    await loader.load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('liste par catégorie', () {
    testWidgets('erreur : texte fixe, jamais celui de l\'exception',
        (t) async {
      await _pumpList(t, fails: true);
      expect(find.text('Impossible de charger les rappels'), findsOneWidget);
      expect(find.text('Vérifiez votre connexion, puis réessayez.'),
          findsOneWidget);
      expect(find.text('Réessayer'), findsOneWidget);
      expect(find.textContaining('boom'), findsNothing);
      expect(find.textContaining('Exception'), findsNothing);
    });

    testWidgets('vide en ligne : message de la catégorie et Rafraîchir forcé',
        (t) async {
      final notifier = await _pumpList(t);
      expect(find.text('Aucun rappel trouvé'), findsOneWidget);
      expect(
          find.text(
              'Aucun rappel dans la catégorie « Cat ». Actualisez pour vérifier.'),
          findsOneWidget);
      notifier.forced.clear();
      await t.tap(find.text('Rafraîchir'));
      await t.pumpAndSettle();
      expect(notifier.forced, [true]);
    });

    testWidgets('erreur : tirer vers le bas actualise', (t) async {
      final notifier = await _pumpList(t, fails: true);
      notifier.forced.clear();
      await _pullDown(t, find.text('Impossible de charger les rappels'));
      expect(notifier.forced, [true]);
    });

    testWidgets('vide : tirer vers le bas actualise', (t) async {
      final notifier = await _pumpList(t);
      notifier.forced.clear();
      await _pullDown(t, find.text('Aucun rappel trouvé'));
      expect(notifier.forced, [true]);
    });

    testWidgets('compteur au singulier', (t) async {
      await _pumpList(t, count: 1);
      expect(find.text('1 résultat'), findsOneWidget);
    });

    testWidgets('compteur au pluriel', (t) async {
      await _pumpList(t, count: 3);
      expect(find.text('3 résultats'), findsOneWidget);
    });

    testWidgets('360 dp et 200 % : aucun débordement', (t) async {
      _setView(t, const Size(360, 800));
      await _pumpList(t, count: 3, textScale: 2);
      expect(t.takeException(), isNull);
    });

    testWidgets('360 dp : les puces de tri sont alignées à droite',
        (t) async {
      _setView(t, const Size(360, 800));
      await _pumpList(t, count: 3);
      final chip = t.getRect(find.widgetWithText(AppChip, 'Ancien'));
      expect(chip.right, closeTo(360 - AppSpacing.lg, 1));
    });

    testWidgets('cartes : marge 16 et écart 8', (t) async {
      _setView(t, const Size(360, 800));
      await _pumpList(t, count: 3);
      final first = t.getRect(find.byType(RappelCard).at(0));
      final second = t.getRect(find.byType(RappelCard).at(1));
      expect(first.left, AppSpacing.lg);
      expect(first.right, 360 - AppSpacing.lg);
      expect(second.top - first.bottom, closeTo(AppSpacing.sm, 0.1));
    });

    testWidgets('écran large : contenu centré et limité à 640', (t) async {
      _setView(t, const Size(1000, 800));
      await _pumpList(t, count: 3);
      final card = t.getRect(find.byType(RappelCard).first);
      expect(card.width, 640 - 2 * AppSpacing.lg);
      expect(card.center.dx, 500);
    });

    testWidgets('recherche : texte indicatif et infobulles', (t) async {
      await _pumpList(t, count: 3);
      expect(find.text('Produit ou marque...'), findsOneWidget);
      expect(find.byTooltip('Rechercher'), findsOneWidget);
      expect(find.byTooltip('Effacer'), findsNothing);
      await t.enterText(find.byType(TextField), 'Produit');
      await t.pumpAndSettle();
      expect(find.byTooltip('Effacer'), findsOneWidget);
    });

    testWidgets('pagination : infobulles', (t) async {
      await _pumpList(t, count: 11);
      expect(find.byTooltip('Page précédente'), findsOneWidget);
      expect(find.byTooltip('Page suivante'), findsOneWidget);
    });
  });
}
