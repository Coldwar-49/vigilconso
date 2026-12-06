---
phase: 05-widget-home-screen
plan: 01
subsystem: widget
tags: [flutter, home_widget, drift, android-widget]
requires: []
provides:
  - WidgetPayload (instantané du rappel le plus récent, toPrefs avec 5 clés)
  - parseWidgetLink (analyse stricte vigilconso://rappel?id=N / home)
  - WidgetSync (refresh / initialLink / clicks, inerte hors Android)
  - LocalRappelStore.findById
affects: [05-02, 05-03]
tech-stack:
  added: [home_widget ^0.10.0]
  patterns: [export conditionnel dart.library.io, service ne levant jamais]
key-files:
  created:
    - lib/services/widget_payload.dart
    - lib/services/widget_link.dart
    - lib/services/widget_service.dart
    - lib/services/widget_service_mobile.dart
    - lib/services/widget_service_stub.dart
    - test/widget_payload_test.dart
    - test/widget_link_test.dart
  modified:
    - pubspec.yaml
    - pubspec.lock
    - lib/data/local_rappel_store.dart
    - test/local_rappel_store_test.dart
decisions:
  - "Clés de prefs : rappel_id, titre, categorie, date_pub, synced_at (String, '' = absent)"
metrics:
  tasks: 2
  completed: 2026-12-06
---

# Phase 5 Plan 01: Couche Dart du widget Summary

Couche Dart testée du widget : instantané du rappel le plus récent, analyse stricte du lien de clic, `findById` et service `WidgetSync` inerte hors Android et sans exception.

## Commits
- 182dddd : payload, lien, findById, dépendance home_widget (tests verts)
- 84a2a13 : service WidgetSync mobile/stub (flutter analyze propre)

## Deviations from Plan
None - plan executé tel qu'écrit. Signatures home_widget 0.10.0 vérifiées dans le cache pub (updateWidget(qualifiedAndroidName:), saveWidgetData<T>, initiallyLaunchedFromHomeWidget, widgetClicked).

## Known Stubs
Aucun.

## Threat Flags
Aucun. T-5-01, T-5-02, T-5-04 mitigés comme prévu.

## Self-Check: PASSED
