import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/services/widget_payload.dart';

/// Pont vers le widget Android. Inerte hors Android ; ne lève jamais (T-5-04).
class WidgetSync {
  WidgetSync._();

  static Future<void> refresh(LocalRappelStore store) async {
    if (!Platform.isAndroid) return;
    try {
      final p = await WidgetPayload.build(store);
      for (final e in p.toPrefs().entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      await HomeWidget.updateWidget(qualifiedAndroidName: kWidgetProviderName);
    } catch (e) {
      debugPrint('WidgetSync: $e');
    }
  }

  static Future<Uri?> initialLink() async {
    if (!Platform.isAndroid) return null;
    try {
      return await HomeWidget.initiallyLaunchedFromHomeWidget();
    } catch (e) {
      debugPrint('WidgetSync: $e');
      return null;
    }
  }

  static Stream<Uri?> clicks() {
    if (!Platform.isAndroid) return const Stream<Uri?>.empty();
    return HomeWidget.widgetClicked;
  }
}
