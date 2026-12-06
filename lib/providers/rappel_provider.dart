// lib/providers/rappel_provider.dart
// Wraps RappelService static methods in a Riverpod AsyncNotifierProvider.
// Pattern: AsyncNotifierProvider (NOT StateNotifierProvider — removed in Riverpod 3.x)
// Source: RESEARCH.md Pattern 1, verified via Context7 riverpod AsyncNotifier docs.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/services/rappel_service.dart';

/// Tracks whether the last fetch returned cached data (UX-05).
final isFromCacheProvider = StateProvider<bool>((ref) => false);

class RappelNotifier extends AsyncNotifier<List<Rappel>> {
  /// Dernière demande de refresh(). Elle prime sur toute réponse plus ancienne.
  Future<List<Rappel>>? _latest;

  @override
  Future<List<Rappel>> build() async {
    _latest = null;
    List<Rappel>? initial;
    Object? failure;
    try {
      initial = await _fetch('all', isStale: () => _latest != null);
    } catch (e) {
      failure = e;
    }
    // Un refresh() lancé pendant ce chargement ne doit pas être écrasé.
    final newer = _latest;
    if (newer != null) return newer;
    if (failure != null) throw failure;
    return initial!;
  }

  /// Refreshes the list for a given category.
  /// Screens call: ref.read(rappelServiceProvider.notifier).refresh(categoryKey: key)
  Future<void> refresh({String categoryKey = 'all', bool forceRefresh = false}) async {
    late final Future<List<Rappel>> request;
    request = _fetch(categoryKey,
        forceRefresh: forceRefresh,
        isStale: () => !identical(_latest, request));
    _latest = request;
    state = const AsyncValue.loading();
    final next = await AsyncValue.guard(() => request);
    if (identical(_latest, request)) state = next;
  }

  Future<List<Rappel>> _fetch(
    String categoryKey, {
    bool forceRefresh = false,
    required bool Function() isStale,
  }) async {
    final result = await RappelService.fetchRappels(
      categoryKey: categoryKey,
      forceRefresh: forceRefresh,
      local: ref.read(localRappelStoreProvider),
    );
    // Side-effect: cache flag for CacheIndicator (UX-05)
    if (!isStale()) {
      ref.read(isFromCacheProvider.notifier).state =
          result['fromCache'] as bool? ?? false;
    }
    if (result.containsKey('error')) throw Exception(result['error']);
    return (result['results'] as List<dynamic>)
        .map((item) => Rappel.fromJson(item))
        .toList();
  }
}

final rappelServiceProvider =
    AsyncNotifierProvider<RappelNotifier, List<Rappel>>(RappelNotifier.new);
