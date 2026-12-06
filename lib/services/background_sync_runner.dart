import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../data/local_rappel_store.dart';
import '../utils/network_policy.dart';
import 'image_store.dart';
import 'sync_service.dart';
import 'widget_payload.dart';
import 'widget_service.dart';

/// Corps testable de la synchronisation en arrière-plan (sans workmanager).
/// Retourne false en cas d'échec (le planificateur réessaiera).
Future<bool> runBackgroundSync({
  AppDatabase? db,
  ImageStore? images,
  Future<List<ConnectivityResult>> Function()? connectivity,
  WidgetRefresher? widgetRefresher,
}) async {
  final database = db ?? AppDatabase();
  try {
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
    if (result.success) {
      // Avant database.close() ; un échec du widget ne change pas le retour.
      try {
        await (widgetRefresher ?? WidgetSync.refresh)(store);
      } catch (e) {
        debugPrint('Background widget refresh: $e');
      }
    }
    return result.success;
  } finally {
    await database.close();
  }
}
