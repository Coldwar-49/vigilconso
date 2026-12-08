// lib/providers/favorites_provider.dart
// Wraps FavoritesService static methods in a Riverpod AsyncNotifierProvider.
// Lock-based race condition fix lives in FavoritesService (Plan 03).
// This provider calls toggleFavorite and invalidates self to trigger rebuild.

import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/services/favorites_enrichment.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/services/image_store_provider.dart';
import 'package:vigiconso/utils/image_utils.dart';

// État de session de l'enrichissement (D-02) : hors du notifier pour survivre
// aux rebuilds (invalidateSelf).
bool _enrichedThisSession = false;
bool _enrichmentRunning = false;

class FavoritesNotifier extends AsyncNotifier<List<Rappel>> {
  @visibleForTesting
  static void resetEnrichmentSessionForTest() {
    _enrichedThisSession = false;
    _enrichmentRunning = false;
  }

  @override
  Future<List<Rappel>> build() async {
    // Déclenché uniquement par une vraie sync réussie de la session (W-4).
    ref.listen<int>(syncSuccessTickProvider, (prev, next) {
      if (next > 0 && !_enrichedThisSession && !_enrichmentRunning) {
        _enrichmentRunning = true;
        unawaited(FavoritesEnrichment.run(local: ref.read(localRappelStoreProvider))
            .then((o) {
          if (o.complete) _enrichedThisSession = true;
          if (o.enriched > 0) ref.invalidateSelf();
        }).catchError((_) {}).whenComplete(() => _enrichmentRunning = false));
      }
    });
    final maps = await FavoritesService.getFavorites();
    return maps.map((m) => Rappel.fromJson(m)).toList();
  }

  /// Toggles, refreshes state; when the recall became a favorite, starts
  /// downloading all its images (D-19: not awaited, outside the
  /// FavoritesService lock, whatever the connection type).
  /// Returns true if the recall is now a favorite.
  Future<bool> toggle(Map<String, dynamic> rappelMap) async {
    await FavoritesService.toggleFavorite(rappelMap);
    final now = await FavoritesService.isFavorite(
        FavoritesService.favoriteKey(rappelMap));
    if (now) {
      try {
        unawaited(ref
            .read(imageStoreProvider)
            .downloadAll(
                ImageUtils.extractImageUrls(rappelMap['liens_vers_les_images']))
            .catchError((_) {}));
      } catch (_) {
        // Image pinning is best-effort; the favorite is already saved.
      }
    }
    ref.invalidateSelf(); // re-calls build() to reflect updated favorites
    return now;
  }
}

final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<Rappel>>(
  FavoritesNotifier.new,
  // Pas de réessai automatique : il masquerait l'erreur de lecture.
  retry: (_, __) => null,
);
