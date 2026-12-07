// État partagé des notifications et interrupteur de l'onglet Alertes (D-07).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/providers/notifications_provider.dart';

import 'helpers/fake_notifications.dart';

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
}
