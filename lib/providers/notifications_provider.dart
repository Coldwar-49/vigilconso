// État partagé des notifications push (D-07), injectable pour les tests.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/services/subscribe_to_newsletter.dart'
    show NotificationService;

abstract class NotificationGateway {
  bool isSubscribed();
  Future<bool> subscribe();
  Future<void> unsubscribe();
  void addObserver(void Function(bool optedIn) listener);
  void removeObserver(void Function(bool optedIn) listener);
}

class OneSignalNotificationGateway implements NotificationGateway {
  @override
  bool isSubscribed() => NotificationService.isSubscribed();

  @override
  Future<bool> subscribe() => NotificationService.subscribe();

  @override
  Future<void> unsubscribe() => NotificationService.unsubscribe();

  @override
  void addObserver(void Function(bool optedIn) listener) =>
      NotificationService.addOptInObserver(listener);

  @override
  void removeObserver(void Function(bool optedIn) listener) =>
      NotificationService.removeOptInObserver(listener);
}

final notificationGatewayProvider =
    Provider<NotificationGateway>((ref) => OneSignalNotificationGateway());

typedef NotificationsState = ({bool enabled, bool busy});

class NotificationsController extends Notifier<NotificationsState> {
  @override
  NotificationsState build() {
    final gateway = ref.watch(notificationGatewayProvider);
    // `state` n'existe pas encore tant que build n'a pas rendu la main.
    var ready = false;
    void onChange(bool optedIn) {
      if (ready && !state.busy) state = (enabled: optedIn, busy: false);
    }

    gateway.addObserver(onChange);
    ref.onDispose(() => gateway.removeObserver(onChange));
    final enabled = gateway.isSubscribed();
    ready = true;
    return (enabled: enabled, busy: false);
  }

  /// Active ou désactive ; renvoie le succès de l'opération demandée.
  /// En cas d'exception, l'état précédent est conservé.
  Future<bool> toggle() async {
    if (state.busy) return false;
    final gateway = ref.read(notificationGatewayProvider);
    final previous = state.enabled;
    state = (enabled: previous, busy: true);
    try {
      if (previous) {
        await gateway.unsubscribe();
        state = (enabled: false, busy: false);
        return true;
      }
      final ok = await gateway.subscribe();
      state = (enabled: ok, busy: false);
      return ok;
    } catch (e) {
      debugPrint('Bascule des notifications échouée : $e');
      state = (enabled: previous, busy: false);
      return false;
    }
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsController, NotificationsState>(
        NotificationsController.new);
