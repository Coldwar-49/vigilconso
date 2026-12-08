// Tests widget de la page d'un seul suivi (HOME-04, D-11).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/screens/follow_rappels_screen.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/services/sync_service.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

import 'helpers/offline_overrides.dart';
import 'helpers/subscription_seed.dart';

const Follow _danone = (isBrand: true, value: 'Danone');

const _rappels = [
  Rappel(id: 1, libelle: 'Yaourt A', marqueProduit: 'Danone'),
  Rappel(id: 2, libelle: 'Yaourt B', marqueProduit: 'Danone'),
  Rappel(id: 3, libelle: 'Yaourt C', marqueProduit: 'Danone'),
];

/// Synchro qui reste en cours tant que [done] n'est pas complété.
class _PendingSync extends FakeSyncController {
  final done = Completer<SyncResult>();

  @override
  Future<SyncResult> sync({bool force = false}) => done.future;
}

Future<void> _pump(
  WidgetTester t,
  Future<FollowResult> Function() load, {
  List<String> readIds = const [],
}) async {
  SharedPreferences.setMockInitialValues(subscriptionPrefs(readIds: readIds));
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(),
      followRappelsProvider(_danone).overrideWith((ref) => load()),
    ],
    child: const MaterialApp(
      home: FollowRappelsScreen(follow: _danone, title: 'Danone'),
    ),
  ));
  await t.pump();
  await t.pump();
}

List<RappelCard> _cards(WidgetTester t) =>
    t.widgetList<RappelCard>(find.byType(RappelCard)).toList();

void main() {
  testWidgets('titre, 3 cartes dont 2 non lues', (t) async {
    t.view.physicalSize = const Size(800, 1600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await _pump(
      t,
      () async => (rappels: _rappels, fromLocal: false),
      readIds: [ReadStatusService.getRappelId(_rappels.first.toJson())],
    );

    expect(find.widgetWithText(AppBar, 'Danone'), findsOneWidget);
    expect(_cards(t), hasLength(3));
    expect(_cards(t).where((c) => !c.isRead), hasLength(2));
  });

  testWidgets('chargement : squelettes', (t) async {
    final pending = Completer<FollowResult>();
    await _pump(t, () => pending.future);

    expect(find.byType(RappelCardShimmer), findsWidgets);
  });

  testWidgets('liste vide en ligne', (t) async {
    await _pump(t, () async => (rappels: <Rappel>[], fromLocal: false));

    expect(find.text('Aucun rappel trouvé pour ce suivi'), findsOneWidget);
    expect(find.text('Tirez vers le bas pour actualiser.'), findsOneWidget);
  });

  testWidgets('liste vide hors ligne : jamais « aucun rappel »', (t) async {
    await _pump(t, () async => (rappels: <Rappel>[], fromLocal: true));

    expect(find.byType(OfflineEmptyState), findsOneWidget);
    expect(find.byType(OfflineLimitNotice), findsOneWidget);
    expect(find.text('Aucun rappel trouvé pour ce suivi'), findsNothing);
  });

  testWidgets('erreur : texte fixe, aucun détail technique', (t) async {
    await _pump(t, () async => throw Exception('boom'));

    expect(find.text('Impossible de charger les rappels.'), findsOneWidget);
    expect(find.text('Vérifiez votre connexion, puis tirez vers le bas.'),
        findsOneWidget);
    expect(find.textContaining('Exception'), findsNothing);
  });

  group('tirer pour actualiser sans liste (D-07-1)', () {
    Future<FakeSyncController> pumpEmpty(WidgetTester t,
        {required bool fromLocal}) async {
      SharedPreferences.setMockInitialValues(subscriptionPrefs());
      final sync = FakeSyncController();
      await t.pumpWidget(ProviderScope(
        overrides: [
          ...offlineTestOverrides(controller: sync),
          followRappelsProvider(_danone).overrideWith(
              (ref) async => (rappels: <Rappel>[], fromLocal: fromLocal)),
        ],
        child: const MaterialApp(
          home: FollowRappelsScreen(follow: _danone, title: 'Danone'),
        ),
      ));
      await t.pumpAndSettle();
      return sync;
    }

    testWidgets('hors ligne : le geste relance la synchro une fois',
        (t) async {
      final sync = await pumpEmpty(t, fromLocal: true);

      await t.drag(find.byType(OfflineEmptyState), const Offset(0, 300));
      await t.pumpAndSettle();

      expect(sync.syncCalls, [true]);
    });

    testWidgets('hors ligne : le geste part aussi du haut de la zone vide',
        (t) async {
      final sync = await pumpEmpty(t, fromLocal: true);

      final top = t.getTopLeft(find.byType(PullToRefresh));
      await t.dragFrom(top + const Offset(8, 8), const Offset(0, 400));
      await t.pumpAndSettle();

      expect(sync.syncCalls, [true]);
    });

    testWidgets('en ligne : le geste relance la synchro une fois', (t) async {
      final sync = await pumpEmpty(t, fromLocal: false);

      await t.drag(find.text('Aucun rappel trouvé pour ce suivi'),
          const Offset(0, 300));
      await t.pumpAndSettle();

      expect(sync.syncCalls, [true]);
    });
  });

  testWidgets('une carte ouverte devient lue au retour', (t) async {
    await _pump(
        t, () async => (rappels: [_rappels.first], fromLocal: false));
    expect(_cards(t).single.isRead, isFalse);

    await t.tap(find.byType(RappelCard));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byType(RappelDetailsPage), findsOneWidget);

    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump();

    expect(find.byType(RappelDetailsPage), findsNothing);
    expect(_cards(t).single.isRead, isTrue);
  });

  testWidgets('rechargement en échec : liste gardée et signalée', (t) async {
    const notice =
        'Liste non actualisée. Vérifiez votre connexion, puis tirez vers le bas.';
    var down = false;
    await _pump(t, () async {
      if (down) throw Exception('boom');
      return (rappels: _rappels, fromLocal: false);
    });
    expect(find.text(notice), findsNothing);

    down = true;
    await t.widget<PullToRefresh>(find.byType(PullToRefresh)).onRefresh();
    await t.pump();

    expect(find.byType(RappelCard), findsWidgets);
    expect(find.text(notice), findsOneWidget);
  });

  testWidgets('quitter la liste pendant la synchro ne lève pas', (t) async {
    SharedPreferences.setMockInitialValues(subscriptionPrefs());
    final sync = _PendingSync();
    await t.pumpWidget(ProviderScope(
      overrides: [
        ...offlineTestOverrides(controller: sync),
        followRappelsProvider(_danone).overrideWith(
            (ref) async => (rappels: _rappels, fromLocal: false)),
      ],
      child: const MaterialApp(home: Scaffold()),
    ));
    final navigator = t.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(
      builder: (_) =>
          const FollowRappelsScreen(follow: _danone, title: 'Danone'),
    ));
    await t.pump();
    await t.pump(const Duration(seconds: 1));

    final refresh =
        t.widget<PullToRefresh>(find.byType(PullToRefresh)).onRefresh();
    navigator.pop();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(FollowRappelsScreen), findsNothing);

    sync.done.complete(const SyncResult(success: true));
    await expectLater(refresh, completes);
  });
}
