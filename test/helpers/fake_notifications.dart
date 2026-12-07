import 'dart:async';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:vigiconso/providers/notifications_provider.dart';

class FakeNotificationGateway implements NotificationGateway {
  FakeNotificationGateway({
    this.subscribed = false,
    this.subscribeResult = true,
    this.subscribeCompleter,
    this.unsubscribeThrows = false,
  });

  bool subscribed;
  bool subscribeResult;

  /// Si fourni, `subscribe()` attend sa résolution.
  Completer<bool>? subscribeCompleter;
  bool unsubscribeThrows;
  int subscribeCalls = 0;
  int unsubscribeCalls = 0;
  final List<void Function(bool)> _observers = [];

  int get observerCount => _observers.length;

  /// Simule un changement fait hors de l'app (réglages système).
  void emitOptedIn(bool v) {
    subscribed = v;
    for (final o in List.of(_observers)) {
      o(v);
    }
  }

  @override
  bool isSubscribed() => subscribed;

  @override
  Future<bool> subscribe() async {
    subscribeCalls++;
    final ok = await (subscribeCompleter?.future ??
        Future<bool>.value(subscribeResult));
    subscribed = ok;
    return ok;
  }

  @override
  Future<void> unsubscribe() async {
    unsubscribeCalls++;
    if (unsubscribeThrows) throw Exception('optOut impossible');
    subscribed = false;
  }

  @override
  void addObserver(void Function(bool optedIn) listener) =>
      _observers.add(listener);

  @override
  void removeObserver(void Function(bool optedIn) listener) =>
      _observers.remove(listener);
}

Override fakeNotificationsOverride(FakeNotificationGateway g) =>
    notificationGatewayProvider.overrideWithValue(g);
