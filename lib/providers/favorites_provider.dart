// lib/providers/favorites_provider.dart
// Wraps FavoritesService static methods in a Riverpod AsyncNotifierProvider.
// Lock-based race condition fix lives in FavoritesService (Plan 03).
// This provider calls toggleFavorite and invalidates self to trigger rebuild.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/services/image_store_provider.dart';
import 'package:vigiconso/utils/image_utils.dart';

class FavoritesNotifier extends AsyncNotifier<List<Rappel>> {
  @override
  Future<List<Rappel>> build() async {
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
    AsyncNotifierProvider<FavoritesNotifier, List<Rappel>>(FavoritesNotifier.new);
