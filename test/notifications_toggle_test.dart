// État partagé des notifications et interrupteur de l'onglet Alertes (D-07).
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/notifications_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/screens/alertes_screen.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

import 'helpers/fake_notifications.dart';
import 'helpers/offline_overrides.dart';

class _EmptySubscriptionNotifier extends SubscriptionNotifier {
  @override
  Future<Subscriptions> build() async =>
      const Subscriptions(brands: [], categories: []);
}

class _FailingSubscriptionNotifier extends SubscriptionNotifier {
  @override
  Future<Subscriptions> build() async => throw Exception('lecture impossible');
}

Future<void> _openAbonnements(
  WidgetTester t,
  FakeNotificationGateway fake, {
  SubscriptionNotifier Function() notifier = _EmptySubscriptionNotifier.new,
}) async {
  await t.pumpWidget(ProviderScope(
    overrides: [
      ...offlineTestOverrides(),
      fakeNotificationsOverride(fake),
      subscriptionProvider.overrideWith(notifier),
      mesAlertesProvider.overrideWith((ref) => const AsyncValue.data([])),
    ],
    child: const MaterialApp(home: AlertesScreen()),
  ));
  await t.pump();
  await t.tap(find.text('Abonnements'));
  await t.pump();
  await t.pump(const Duration(milliseconds: 400));
}

SwitchListTile _switch(WidgetTester t) =>
    t.widget<SwitchListTile>(find.byType(SwitchListTile));

ProviderContainer _container(FakeNotificationGateway fake) {
  final container =
      ProviderContainer(overrides: [fakeNotificationsOverride(fake)]);
  addTearDown(container.dispose);
  container.listen(notificationsProvider, (_, __) {});
  return container;
}

void main() {
  group('notificationsProvider', () {
    test('reflète l\'abonnement au démarrage', () {
      final c = _container(FakeNotificationGateway());
      expect(c.read(notificationsProvider), (enabled: false, busy: false));
    });

    test('active, avec busy pendant l\'attente', () async {
      final completer = Completer<bool>();
      final c = _container(
          FakeNotificationGateway(subscribeCompleter: completer));
      final result = c.read(notificationsProvider.notifier).toggle();
      expect(c.read(notificationsProvider), (enabled: false, busy: true));
      completer.complete(true);
      expect(await result, isTrue);
      expect(c.read(notificationsProvider), (enabled: true, busy: false));
    });

    test('un refus laisse les notifications désactivées', () async {
      final c = _container(FakeNotificationGateway(subscribeResult: false));
      expect(await c.read(notificationsProvider.notifier).toggle(), isFalse);
      expect(c.read(notificationsProvider), (enabled: false, busy: false));
    });

    test('désactive les notifications', () async {
      final fake = FakeNotificationGateway(subscribed: true);
      final c = _container(fake);
      expect(await c.read(notificationsProvider.notifier).toggle(), isTrue);
      expect(fake.unsubscribeCalls, 1);
      expect(c.read(notificationsProvider), (enabled: false, busy: false));
    });

    test('un échec conserve l\'état précédent', () async {
      final c = _container(FakeNotificationGateway(
          subscribed: true, unsubscribeThrows: true));
      expect(await c.read(notificationsProvider.notifier).toggle(), isFalse);
      expect(c.read(notificationsProvider), (enabled: true, busy: false));
    });

    test('ignore un second toggle pendant busy', () async {
      final completer = Completer<bool>();
      final fake = FakeNotificationGateway(subscribeCompleter: completer);
      final c = _container(fake);
      final first = c.read(notificationsProvider.notifier).toggle();
      expect(await c.read(notificationsProvider.notifier).toggle(), isFalse);
      expect(fake.subscribeCalls, 1);
      expect(fake.unsubscribeCalls, 0);
      completer.complete(true);
      await first;
    });

    test('suit l\'observateur et le retire à la fermeture', () {
      final fake = FakeNotificationGateway();
      final c = _container(fake);
      fake.emitOptedIn(true);
      expect(c.read(notificationsProvider).enabled, isTrue);
      c.dispose();
      expect(fake.observerCount, 0);
    });
  });

  group('Interrupteur Alertes', () {
    testWidgets("affiche l'état actuel", (t) async {
      await _openAbonnements(t, FakeNotificationGateway(subscribed: true));
      expect(find.text('Notifications des rappels'), findsOneWidget);
      expect(find.text('Être alerté des nouveaux rappels'), findsOneWidget);
      expect(_switch(t).value, isTrue);
    });

    testWidgets('désactive au toucher', (t) async {
      final fake = FakeNotificationGateway(subscribed: true);
      await _openAbonnements(t, fake);
      await t.tap(find.byType(SwitchListTile));
      await t.pump();
      expect(fake.unsubscribeCalls, 1);
      expect(_switch(t).value, isFalse);
    });

    testWidgets("signale l'échec de la désactivation", (t) async {
      await _openAbonnements(
          t,
          FakeNotificationGateway(
              subscribed: true, unsubscribeThrows: true));
      await t.tap(find.byType(SwitchListTile));
      await t.pump();
      expect(find.text('Notifications non désactivées. Réessayez.'),
          findsOneWidget);
      expect(_switch(t).value, isTrue);
    });

    testWidgets("signale le refus de l'activation", (t) async {
      await _openAbonnements(
          t, FakeNotificationGateway(subscribeResult: false));
      await t.tap(find.byType(SwitchListTile));
      await t.pump();
      expect(
          find.text('Notifications non activées. '
              'Vérifiez les réglages de votre appareil.'),
          findsOneWidget);
      expect(_switch(t).value, isFalse);
    });

    testWidgets('est inactif pendant la bascule', (t) async {
      final completer = Completer<bool>();
      await _openAbonnements(
          t, FakeNotificationGateway(subscribeCompleter: completer));
      await t.tap(find.byType(SwitchListTile));
      await t.pump();
      expect(_switch(t).onChanged, isNull);
      completer.complete(true);
      await t.pump();
      expect(_switch(t).onChanged, isNotNull);
      expect(_switch(t).value, isTrue);
    });

    testWidgets('reste visible si les abonnements sont illisibles', (t) async {
      await _openAbonnements(t, FakeNotificationGateway(),
          notifier: _FailingSubscriptionNotifier.new);
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Impossible de lire vos abonnements.'), findsOneWidget);
      expect(find.byType(RappelCardShimmer), findsNothing);
      expect(find.byType(SwitchListTile), findsOneWidget);
      expect(find.textContaining('Exception'), findsNothing);
    });
  });
}
