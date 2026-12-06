import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:workmanager/workmanager.dart';

import '../utils/intl_init.dart';
import 'background_sync_runner.dart';

/// Point d'entrée du moteur Flutter d'arrière-plan.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await ensureFrDateFormatting();
      return await runBackgroundSync();
    } catch (e, st) {
      debugPrint('BackgroundSync task "$task" FAILED: $e\n$st');
      return false;
    }
  });
}

class BackgroundSync {
  /// Nom fixe : le renommer exigerait d'annuler l'ancienne tâche.
  static const taskName = 'com.example.vigilconso.sync';

  static bool get _supported => Platform.isAndroid || Platform.isIOS;

  static Future<void> register() async {
    if (!_supported) return;
    try {
      await Workmanager().initialize(callbackDispatcher);
      await Workmanager().registerPeriodicTask(
        taskName,
        taskName,
        frequency: const Duration(hours: 6),
        constraints: Constraints(networkType: NetworkType.connected),
        existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
      );
    } catch (e) {
      debugPrint('BackgroundSync.register: $e');
    }
  }
}
