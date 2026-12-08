// Feed of recalls for followed brands/categories (ALRT-05).
// Fetches on its own, independent of the category browsed in the main list.
// When subscriptions are empty, returns an empty list (never all rappels).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/subscription_service.dart';

/// Indique si le dernier résultat du Fil provient de la base locale (D-14).
class FilSourceNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool v) {
    if (state != v) state = v;
  }
}

final filFromLocalProvider =
    NotifierProvider<FilSourceNotifier, bool>(FilSourceNotifier.new);

/// Recalls fetched for the current subscriptions.
final alertesRappelsProvider = FutureProvider<List<Rappel>>((ref) async {
  final subs = await ref.watch(subscriptionProvider.future);
  final results = await RappelService.fetchSubscribedRappels(
    brands: subs.brands,
    categories: subs.categories,
    local: ref.read(localRappelStoreProvider),
    // Appelé après l'attente HTTP : jamais pendant le build du provider.
    onSource: (fromLocal) =>
        ref.read(filFromLocalProvider.notifier).set(fromLocal),
  );
  return results.map(Rappel.fromJson).toList();
  // Pas de réessai automatique : il garderait le squelette au lieu de l'erreur.
}, retry: (_, __) => null);

/// Rappels filtered by user subscriptions (brand OR category match).
final mesAlertesProvider = Provider<AsyncValue<List<Rappel>>>((ref) {
  final rappelsAsync = ref.watch(alertesRappelsProvider);
  final subs = ref.watch(subscriptionProvider).value;

  return rappelsAsync.whenData(
    (rappels) => rappels
        .where((r) => SubscriptionService.matchesSubscriptions(
              r.marqueProduit,
              r.categorieProduit ?? '',
              subs?.brands ?? const [],
              subs?.categories ?? const [],
            ))
        .toList(),
  );
});
