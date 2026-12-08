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
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/categories_screen.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/widgets/filter_panel.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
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
  bool offline = false,
}) async {
  final notifier = _Notifier(count: count, fails: fails);
  await t.pumpWidget(ProviderScope(
    retry: (_, __) => null,
    overrides: [
      ...offlineTestOverrides(initial: SyncStatus(offline: offline)),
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

Future<void> _pumpPanel(
  WidgetTester t, {
  void Function(FilterState)? onApply,
  VoidCallback? onReset,
  FilterState initial = FilterState.empty,
  double textScale = 1,
}) async {
  await t.pumpWidget(MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => FilterPanel(
              initialState: initial,
              onApply: onApply ?? (_) {},
              onReset: onReset ?? () {},
            ),
          ),
          child: const Text('ouvrir'),
        ),
      ),
    ),
  ));
  await t.tap(find.text('ouvrir'));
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

    testWidgets('360 x 640 : rien ne recouvre « Page suivante »', (t) async {
      _setView(t, const Size(360, 640));
      await _pumpList(t, count: 11);
      expect(find.byType(FloatingActionButton), findsNothing);
      await t.tap(find.byTooltip('Page suivante'));
      await t.pumpAndSettle();
      expect(find.text('Page 2 / 2'), findsOneWidget);
    });

    testWidgets('« Actualiser » est dans la barre et force le rechargement',
        (t) async {
      final notifier = await _pumpList(t, count: 3);
      notifier.forced.clear();
      final refresh = find.descendant(
          of: find.byType(AppBar), matching: find.byTooltip('Actualiser'));
      expect(refresh, findsOneWidget);
      await t.tap(refresh);
      await t.pumpAndSettle();
      expect(notifier.forced, [true]);
    });

    testWidgets('360 x 640 et 200 % avec pagination : aucune exception',
        (t) async {
      _setView(t, const Size(360, 640));
      await _pumpList(t, count: 11, textScale: 2);
      expect(t.takeException(), isNull);
    });
  });

  group('recherche sans résultat', () {
    Future<void> search(WidgetTester t) async {
      await t.enterText(find.byType(TextField), 'zzz');
      await t.pumpAndSettle();
    }

    testWidgets('ne prétend pas que la catégorie est vide', (t) async {
      await _pumpList(t, count: 3);
      await search(t);
      expect(find.text('Aucun résultat pour « zzz »'), findsOneWidget);
      expect(
          find.text('Aucun des rappels chargés dans la catégorie « Cat » ne '
              'correspond. D\'autres rappels peuvent exister.'),
          findsOneWidget);
      expect(find.textContaining('Aucun rappel dans la catégorie'),
          findsNothing);
    });

    testWidgets('« Effacer la recherche » réaffiche les rappels', (t) async {
      _setView(t, const Size(360, 800));
      await _pumpList(t, count: 3);
      await search(t);
      await t.tap(find.text('Effacer la recherche'));
      await t.pumpAndSettle();
      expect(t.widget<TextField>(find.byType(TextField)).controller!.text, '');
      expect(find.text('3 résultats'), findsOneWidget);
      expect(find.byType(RappelCard), findsNWidgets(3));
    });

    testWidgets('catégorie vide avec saisie : message de la catégorie',
        (t) async {
      await _pumpList(t);
      await search(t);
      expect(find.text('Aucun rappel trouvé'), findsOneWidget);
      expect(find.text('Rafraîchir'), findsOneWidget);
      expect(find.text('Effacer la recherche'), findsNothing);
    });

    testWidgets('hors ligne : état hors ligne inchangé', (t) async {
      await _pumpList(t, count: 3, offline: true);
      await search(t);
      expect(find.byType(OfflineEmptyState), findsOneWidget);
      expect(find.text('Effacer la recherche'), findsNothing);
    });

    testWidgets('360 x 640 et 200 % : aucune exception', (t) async {
      _setView(t, const Size(360, 640));
      await _pumpList(t, count: 3, textScale: 2);
      await search(t);
      expect(t.takeException(), isNull);
    });
  });

  group('filtres et catégories', () {
    testWidgets('filtres : 3 en-têtes, aucun niveau de risque', (t) async {
      _setView(t, const Size(800, 1600));
      await _pumpPanel(t);
      for (final title in [
        'Période',
        'Marque / mot-clé',
        'Statut',
      ]) {
        expect(find.widgetWithText(SectionHeader, title), findsOneWidget);
      }
      expect(find.byType(SectionHeader), findsNWidgets(3));
      for (final gone in ['Niveau de risque', 'Grave', 'Modéré', 'Faible']) {
        expect(find.text(gone), findsNothing, reason: gone);
      }
    });

    testWidgets('filtres : Réinitialiser appelle onReset', (t) async {
      _setView(t, const Size(800, 1600));
      var resets = 0;
      await _pumpPanel(t, onReset: () => resets++);
      final button = find.widgetWithText(AppButton, 'Réinitialiser');
      expect(t.widget<AppButton>(button).variant, AppButtonVariant.tertiary);
      await t.tap(button);
      await t.pumpAndSettle();
      expect(resets, 1);
      expect(find.byType(FilterPanel), findsNothing);
    });

    testWidgets('filtres : Appliquer renvoie la sélection', (t) async {
      _setView(t, const Size(800, 1600));
      FilterState? applied;
      await _pumpPanel(t, onApply: (s) => applied = s);
      await t.tap(find.text('7 jours'));
      await t.tap(find.text('Non lus'));
      await t.enterText(find.byType(TextField), ' Danone ');
      await t.tap(find.text('Appliquer les filtres'));
      await t.pumpAndSettle();
      expect(applied!.dateDays, 7);
      expect(applied!.customDateRange, isNull);
      expect(applied!.brandKeyword, 'Danone');
      expect(applied!.readFilter, 'unread');
    });

    testWidgets('filtres : 360 dp et 200 % sans débordement', (t) async {
      _setView(t, const Size(360, 800));
      await _pumpPanel(t, textScale: 2);
      expect(t.takeException(), isNull);
      await t.scrollUntilVisible(find.text('Appliquer les filtres'), 200,
          scrollable: find
              .descendant(
                  of: find.byType(FilterPanel),
                  matching: find.byType(Scrollable))
              .first);
      expect(t.takeException(), isNull);
    });

    testWidgets('catégories : en-tête et icônes décoratives', (t) async {
      final semantics = t.ensureSemantics();
      await t.pumpWidget(
          MaterialApp(theme: AppTheme.light, home: const CategoriesScreen()));
      expect(
          find.widgetWithText(SectionHeader, 'Sélectionnez une catégorie'),
          findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Icône de')), findsNothing);
      semantics.dispose();
    });

    testWidgets('catégories : une carte ouvre la liste de sa clé', (t) async {
      await t.pumpWidget(ProviderScope(
        overrides: [
          ...offlineTestOverrides(),
          rappelServiceProvider.overrideWith(_Notifier.new),
        ],
        child: MaterialApp(
            theme: AppTheme.light, home: const CategoriesScreen()),
      ));
      await t.tap(find.text('Produits alimentaires, boissons, additifs, '
          'compléments...'));
      await t.pumpAndSettle();
      final screen =
          t.widget<RappelListScreen>(find.byType(RappelListScreen));
      expect(screen.categoryKey, 'alimentation');
    });
  });
}
