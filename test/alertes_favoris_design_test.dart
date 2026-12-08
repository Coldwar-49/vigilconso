// SCRN-03 : Fil, abonnements et favoris au nouveau design.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/screens/mes_alertes_screen.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';

import 'helpers/offline_overrides.dart';

const _rappels = [
  Rappel(id: 1, libelle: 'Yaourt A', marqueProduit: 'Danone'),
  Rappel(id: 2, libelle: 'Yaourt B', marqueProduit: 'Danone'),
];

class _Subs extends SubscriptionNotifier {
  @override
  Future<Subscriptions> build() async =>
      const Subscriptions(brands: ['Danone'], categories: []);
}

class _FailingOnceSubs extends SubscriptionNotifier {
  static int builds = 0;

  @override
  Future<Subscriptions> build() async {
    if (builds++ == 0) throw Exception('boom');
    return const Subscriptions(brands: [], categories: []);
  }
}

Future<void> _pumpFil(
  WidgetTester t, {
  FakeSyncController? controller,
  Future<List<Rappel>> Function()? fetch,
  SubscriptionNotifier Function() subs = _Subs.new,
}) async {
  SharedPreferences.setMockInitialValues({});
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(controller: controller),
      subscriptionProvider.overrideWith(subs),
      if (fetch != null) alertesRappelsProvider.overrideWith((ref) => fetch()),
    ],
    child: const MaterialApp(home: Scaffold(body: MesAlertesScreen())),
  ));
  await t.pumpAndSettle();
}

void _phone(WidgetTester t) {
  t.view.physicalSize = const Size(360, 800);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
}

void _expectFilError() {
  expect(find.text('Impossible de charger les rappels'), findsOneWidget);
  expect(
      find.text('Vérifiez votre connexion, puis réessayez.'), findsOneWidget);
  expect(find.text('Réessayer'), findsOneWidget);
  expect(find.textContaining('boom'), findsNothing);
  expect(find.textContaining('Exception'), findsNothing);
  expect(find.textContaining('Erreur :'), findsNothing);
}

void main() {
  group('Fil', () {
    testWidgets('erreur : texte fixe et « Réessayer » qui recharge',
        (t) async {
      var down = true;
      await _pumpFil(t, fetch: () async {
        if (down) throw Exception('boom');
        return _rappels;
      });
      _expectFilError();

      down = false;
      await t.tap(find.text('Réessayer'));
      await t.pumpAndSettle();

      expect(find.byType(RappelCard), findsNWidgets(2));
    });

    testWidgets('abonnements illisibles : « Réessayer » les relit', (t) async {
      _FailingOnceSubs.builds = 0;
      await _pumpFil(t, subs: _FailingOnceSubs.new);
      _expectFilError();

      await t.tap(find.text('Réessayer'));
      await t.pumpAndSettle();

      expect(_FailingOnceSubs.builds, 2);
      expect(find.text('Aucun rappel pour vos abonnements'), findsOneWidget);
    });

    testWidgets('vide hors ligne : le geste depuis le haut relance la synchro',
        (t) async {
      final sync = FakeSyncController();
      await _pumpFil(t, controller: sync, fetch: () async => const []);
      ProviderScope.containerOf(t.element(find.byType(MesAlertesScreen)))
          .read(filFromLocalProvider.notifier)
          .set(true);
      await t.pumpAndSettle();

      final top = t.getTopLeft(find.byType(PullToRefresh));
      await t.dragFrom(top + const Offset(8, 8), const Offset(0, 400));
      await t.pumpAndSettle();

      expect(sync.syncCalls, [true]);
    });

    testWidgets('cartes séparées de 8 px, marge horizontale 16', (t) async {
      _phone(t);
      await _pumpFil(t, fetch: () async => _rappels);

      final first = t.getRect(find.byType(RappelCard).first);
      final second = t.getRect(find.byType(RappelCard).last);
      expect(second.top - first.bottom, 8);
      expect(first.left, 16);
      expect(360 - first.right, 16);
    });
  });
}
