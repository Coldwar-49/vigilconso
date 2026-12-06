// Liste des rappels et Fil : bandeau unique, sync forcée, repli hors ligne.
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/alertes_screen.dart';
import 'package:vigiconso/screens/mes_alertes_screen.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';

import 'helpers/offline_overrides.dart';

const _rappel = Rappel(
  id: 1,
  libelle: 'Yaourt',
  marqueProduit: 'Marque',
  categorieProduit: 'alimentation',
);

final _last = DateTime.utc(2026, 12, 1, 10);
final _offline = SyncStatus(lastSuccessAt: _last, offline: true);
final _online = SyncStatus(lastSuccessAt: _last);

class _SpyNotifier extends RappelNotifier {
  _SpyNotifier(this.rappels);
  final List<Rappel> rappels;
  final List<String> categories = [];
  final List<bool> forced = [];

  @override
  Future<List<Rappel>> build() async => rappels;

  @override
  Future<void> refresh(
      {String categoryKey = 'all', bool forceRefresh = false}) async {
    categories.add(categoryKey);
    forced.add(forceRefresh);
    state = AsyncValue.data(rappels);
  }
}

Future<void> _pumpList(
  WidgetTester t, {
  required _SpyNotifier spy,
  required FakeSyncController controller,
  bool fromLocal = false,
  bool fromDrift = false,
  String categoryKey = 'all',
}) async {
  SharedPreferences.setMockInitialValues({});
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(controller: controller),
      rappelServiceProvider.overrideWith(() => spy),
      listFromLocalProvider.overrideWith((ref) => fromLocal),
      listFromDriftProvider.overrideWith((ref) => fromDrift),
    ],
    child: MaterialApp(
      home: RappelListScreen(categoryKey: categoryKey, categoryTitle: 'Cat'),
    ),
  ));
  await t.pumpAndSettle();
}

Future<void> _pumpFil(
  WidgetTester t, {
  required FakeSyncController controller,
  List<Rappel> rappels = const [_rappel],
  Future<List<Rappel>> Function()? fetch,
  bool tabs = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(controller: controller),
      alertesRappelsProvider.overrideWith((ref) => fetch?.call() ?? Future.value(rappels)),
      mesAlertesProvider.overrideWith((ref) => ref.watch(alertesRappelsProvider)),
    ],
    child: MaterialApp(
      home: tabs ? const AlertesScreen() : const Scaffold(body: MesAlertesScreen()),
    ),
  ));
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('fr_FR'));

  group('SyncStatusBanner', () {
    testWidgets('taille nulle sans rien à afficher', (t) async {
      await t.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(),
        child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
      ));
      expect(t.getSize(find.byType(SyncStatusBanner)), Size.zero);
    });

    testWidgets('visible hors ligne', (t) async {
      await t.pumpWidget(ProviderScope(
        overrides: offlineTestOverrides(initial: _offline),
        child: const MaterialApp(home: Scaffold(body: SyncStatusBanner())),
      ));
      expect(find.textContaining('Hors ligne'), findsOneWidget);
    });
  });

  group('Liste des rappels', () {
    testWidgets('hors ligne : un seul bandeau avec la date', (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const [_rappel]),
          controller: FakeSyncController(_offline));
      expect(find.textContaining('Hors ligne · données du'), findsOneWidget);
      expect(find.textContaining('Mis à jour'), findsNothing);
    });

    testWidgets('en ligne : ligne discrète Mis à jour', (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const [_rappel]),
          controller: FakeSyncController(_online));
      expect(find.textContaining('Mis à jour'), findsOneWidget);
      expect(find.textContaining('Hors ligne'), findsNothing);
    });

    testWidgets('tirer pour actualiser force la sync et le rechargement',
        (t) async {
      final spy = _SpyNotifier(const [_rappel]);
      final c = FakeSyncController(_online);
      await _pumpList(t, spy: spy, controller: c, categoryKey: 'alimentation');
      spy.forced.clear();
      spy.categories.clear();
      await t.drag(find.text('Yaourt'), const Offset(0, 400),
          kind: PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      expect(c.syncCalls, contains(true));
      expect(spy.forced, [true]);
      expect(spy.categories, ['alimentation']);
    });

    testWidgets('instantané drift non vide : mention des 30 jours',
        (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const [_rappel]),
          controller: FakeSyncController(_offline),
          fromLocal: true,
          fromDrift: true);
      expect(find.text(kOfflineLimitText), findsOneWidget);
    });

    testWidgets('cache SP périmé non vide : pas de mention des 30 jours',
        (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const [_rappel]),
          controller: FakeSyncController(_offline),
          fromLocal: true);
      expect(find.textContaining('30 derniers jours'), findsNothing);
    });

    testWidgets('drift vide : état neutre hors ligne, jamais Aucun rappel',
        (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const []),
          controller: FakeSyncController(_offline),
          fromLocal: true,
          fromDrift: true);
      expect(
          find.textContaining(
              'Seuls les rappels des 30 derniers jours sont disponibles hors ligne'),
          findsOneWidget);
      expect(find.textContaining('Aucun rappel trouvé'), findsNothing);
    });

    testWidgets('cache SP périmé vide : neutre sans revendiquer 30 jours',
        (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const []),
          controller: FakeSyncController(_offline),
          fromLocal: true);
      expect(find.textContaining('Les données hors ligne sont incomplètes'),
          findsOneWidget);
      expect(find.textContaining('30 derniers jours'), findsNothing);
      expect(find.textContaining('Aucun rappel trouvé'), findsNothing);
    });

    testWidgets('cache frais hors ligne : recherche sans résultat neutre',
        (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const [_rappel]),
          controller: FakeSyncController(_offline));
      await t.enterText(find.byType(TextField), 'zzz');
      await t.pumpAndSettle();
      expect(find.textContaining('Les données hors ligne sont incomplètes'),
          findsOneWidget);
      expect(find.textContaining('Aucun rappel trouvé'), findsNothing);
      expect(find.textContaining('30 derniers jours'), findsNothing);
    });

    testWidgets('en ligne vide : état existant inchangé', (t) async {
      await _pumpList(t,
          spy: _SpyNotifier(const []), controller: FakeSyncController(_online));
      expect(find.text('Aucun rappel trouvé'), findsOneWidget);
      expect(find.textContaining('30 derniers jours'), findsNothing);
    });

    testWidgets('recharge la catégorie courante après une sync réussie',
        (t) async {
      final spy = _SpyNotifier(const [_rappel]);
      final c = FakeSyncController(_offline);
      await _pumpList(t,
          spy: spy, controller: c, fromLocal: true, categoryKey: 'alimentation');
      spy.categories.clear();
      c.setStatus(SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 2)));
      await t.pumpAndSettle();
      expect(spy.categories, ['alimentation']);
    });
  });

  group('Fil des alertes', () {
    testWidgets('bandeau hors ligne', (t) async {
      await _pumpFil(t, controller: FakeSyncController(_offline));
      expect(find.textContaining('Hors ligne · données du'), findsOneWidget);
    });

    testWidgets('ligne Mis à jour en ligne', (t) async {
      await _pumpFil(t, controller: FakeSyncController(_online));
      expect(find.textContaining('Mis à jour'), findsOneWidget);
    });

    testWidgets('filFromLocalProvider pilote le bandeau (B3)', (t) async {
      final c = FakeSyncController(_online);
      await _pumpFil(t, controller: c);
      final container = ProviderScope.containerOf(
          t.element(find.byType(MesAlertesScreen)));
      container.read(filFromLocalProvider.notifier).set(true);
      await t.pumpAndSettle();
      expect(c.requestFailures, 1);
      expect(find.text(kOfflineLimitText), findsOneWidget);
      container.read(filFromLocalProvider.notifier).set(false);
      await t.pumpAndSettle();
      expect(c.requestSuccesses, 1);
      expect(find.text(kOfflineLimitText), findsNothing);
    });

    testWidgets('Fil local vide : état neutre, pas Aucun rappel (B4)',
        (t) async {
      final c = FakeSyncController(_offline);
      await _pumpFil(t, controller: c, rappels: const []);
      final container = ProviderScope.containerOf(
          t.element(find.byType(MesAlertesScreen)));
      container.read(filFromLocalProvider.notifier).set(true);
      await t.pumpAndSettle();
      expect(find.textContaining('30 derniers jours'), findsWidgets);
      expect(find.text('Aucun résultat dans les données hors ligne'),
          findsOneWidget);
      expect(find.text('Aucun rappel pour vos abonnements'), findsNothing);
    });

    testWidgets('Fil vide en ligne : état existant', (t) async {
      await _pumpFil(t,
          controller: FakeSyncController(_online), rappels: const []);
      expect(find.text('Aucun rappel pour vos abonnements'), findsOneWidget);
    });

    testWidgets('needsFirstSync : vue D-08 dans le Fil (B5)', (t) async {
      final c = FakeSyncController(
          const SyncStatus(localEmpty: true, noConnectivity: true, offline: true));
      await _pumpFil(t, controller: c);
      expect(
          find.text(
              'Connectez-vous une première fois pour télécharger les rappels'),
          findsOneWidget);
      await t.tap(find.text('Réessayer'));
      await t.pump();
      expect(c.syncCalls, [true]);
    });

    testWidgets('tirer pour actualiser force la sync et recharge', (t) async {
      var fetches = 0;
      final c = FakeSyncController(_online);
      await _pumpFil(t, controller: c, fetch: () async {
        fetches++;
        return const [_rappel];
      });
      expect(fetches, 1);
      await t.drag(find.text('Yaourt'), const Offset(0, 400),
          kind: PointerDeviceKind.mouse);
      await t.pumpAndSettle();
      expect(c.syncCalls, contains(true));
      expect(fetches, 2);
    });

    testWidgets('nouvelle sync réussie : le Fil est rechargé', (t) async {
      var fetches = 0;
      final c = FakeSyncController(_offline);
      await _pumpFil(t, controller: c, fetch: () async {
        fetches++;
        return const [_rappel];
      });
      c.setStatus(SyncStatus(lastSuccessAt: DateTime.utc(2026, 12, 3)));
      await t.pumpAndSettle();
      expect(fetches, 2);
    });
  });

  testWidgets('sous-onglet Abonnements reste utilisable en D-08', (t) async {
    final c = FakeSyncController(
        const SyncStatus(localEmpty: true, noConnectivity: true, offline: true));
    await _pumpFil(t, controller: c, tabs: true);
    expect(find.text('Réessayer'), findsOneWidget);
    await t.tap(find.text('Abonnements'));
    await t.pumpAndSettle();
    expect(
        find.text(
            'Connectez-vous une première fois pour télécharger les rappels'),
        findsNothing);
  });

  testWidgets('les textes hors ligne ne disent jamais Aucun rappel',
      (t) async {
    for (final w in const [
      OfflineLimitNotice(),
      OfflineEmptyState(),
      OfflineEmptyState(limitedTo30Days: false),
    ]) {
      await t.pumpWidget(MaterialApp(home: Scaffold(body: w)));
      expect(find.textContaining('Aucun rappel'), findsNothing);
      expect(find.textContaining('non rappelé'), findsNothing);
    }
  });
}
