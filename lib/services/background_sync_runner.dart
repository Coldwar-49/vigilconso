import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../data/local_rappel_store.dart';
import '../utils/intl_init.dart';
import '../utils/network_policy.dart';
import 'image_store.dart';
import 'sync_service.dart';
import 'widget_payload.dart';
import 'widget_service.dart';

/// Corps testable de la synchronisation en arrière-plan (sans workmanager).
/// Retourne false si la synchro OU le rafraîchissement du widget échoue
/// (le planificateur réessaiera).
Future<bool> runBackgroundSync({
  AppDatabase? db,
  ImageStore? images,
  Future<List<ConnectivityResult>> Function()? connectivity,
  WidgetRefresher? widgetRefresher,
}) async {
  final database = db ?? AppDatabase();
  try {
    await ensureFrDateFormatting(); // CR-01 : main() ne tourne pas dans l'isolate Workmanager
    final store = LocalRappelStore(database);
    final imgs = images ?? ImageStore();

    List<ConnectivityResult> results;
    try {
      results = await (connectivity ?? Connectivity().checkConnectivity)();
    } catch (_) {
      results = const [];
    }

    final result = await SyncService(store, images: imgs)
        .sync(allowImagePrefetch: allowsImagePrefetch(results));

    final prefetch = result.imagePrefetch;
    if (prefetch != null) {
      try {
        await prefetch.timeout(const Duration(minutes: 8));
      } catch (e) {
        debugPrint('Background prefetch: $e');
      }
    }
    if (!result.success) return false;
    // Avant database.close(). Un échec du widget n'est plus silencieux :
    // false => Workmanager réessaie (backoff) et l'erreur est journalisée.
    try {
      await (widgetRefresher ?? WidgetSync.refresh)(store);
    } catch (e, st) {
      debugPrint('BackgroundSync: widget refresh FAILED: $e\n$st');
      return false;
    }
    return true;
  } finally {
    await database.close();
  }
}
