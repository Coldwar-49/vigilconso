// Implémentation mobile (Android / iOS) — utilise OneSignal
// Aussi compilée sur desktop (dart.library.io), où le plugin n'existe pas.
import 'dart:io' show Platform;

import 'package:onesignal_flutter/onesignal_flutter.dart';

class NotificationService {
  static bool get _supported => Platform.isAndroid || Platform.isIOS;

  static void initialize(String appId) {
    if (!_supported) return;
    OneSignal.initialize(appId);
  }

  static bool isSubscribed() {
    if (!_supported) return false;
    return OneSignal.User.pushSubscription.optedIn ?? false;
  }

  static Future<bool> subscribe() async {
    if (!_supported) return false;
    final granted = await OneSignal.Notifications.requestPermission(true);
    if (granted) await OneSignal.User.pushSubscription.optIn();
    return granted;
  }

  static Future<void> unsubscribe() async {
    if (!_supported) return;
    await OneSignal.User.pushSubscription.optOut();
  }

  static final Map<void Function(bool), OnPushSubscriptionChangeObserver>
      _observers = {};

  /// Prévient [listener] quand l'abonnement change (réglages système,
  /// permission).
  static void addOptInObserver(void Function(bool optedIn) listener) {
    if (!_supported) return;
    void wrapper(OSPushSubscriptionChangedState s) =>
        listener(s.current.optedIn);
    _observers[listener] = wrapper;
    OneSignal.User.pushSubscription.addObserver(wrapper);
  }

  static void removeOptInObserver(void Function(bool optedIn) listener) {
    if (!_supported) return;
    final wrapper = _observers.remove(listener);
    if (wrapper != null) {
      OneSignal.User.pushSubscription.removeObserver(wrapper);
    }
  }
}
