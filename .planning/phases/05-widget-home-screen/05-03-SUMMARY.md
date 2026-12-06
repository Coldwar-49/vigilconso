---
phase: 05-widget-home-screen
plan: 03
subsystem: widget
tags: [flutter, riverpod, home_widget, navigation]
requires: [05-01]
provides:
  - widgetRefresherProvider (rafraîchissement widget après synchro / lancement / fond)
  - appNavigatorKey, openWidgetLink, WidgetLinkHost (clic widget -> fiche)
affects: [lib/main.dart]
key-files:
  created:
    - lib/services/widget_link_handler.dart
    - lib/widgets/widget_link_host.dart
    - test/widget_refresh_hooks_test.dart
    - test/widget_link_host_test.dart
  modified:
    - lib/providers/sync_provider.dart
    - lib/widgets/sync_trigger_host.dart
    - lib/services/background_sync_runner.dart
    - lib/main.dart
    - test/background_sync_test.dart
decisions:
  - "Refresh widget dans un try/catch : un échec n'altère jamais SyncResult ni le retour de runBackgroundSync"
  - "WidgetLinkHost reçoit navigatorKey optionnel pour être testable"
metrics:
  completed: 2026-12-06
  tasks: 2
---

# Phase 5 Plan 03: câblage widget <-> app Summary

Le widget est rafraîchi après chaque synchro réussie (premier plan et fond, avant `database.close()`) et au lancement. Un clic sur le widget (app fermée via initialLink, ou ouverte via clicks) ouvre la fiche du rappel ; le retour ramène à l'accueil.

## Commits
- cf7d0f9 : rafraîchissement widget (sync_provider, SyncTriggerHost, runBackgroundSync)
- 90e49ee : navigation au clic (handler, WidgetLinkHost, main.dart)

## Deviations from Plan
Aucune.

## Vérification
- Tests ciblés des deux tâches (widget_refresh_hooks, background_sync, sync_triggers, sync_service, widget_link_host, widget_link) : verts.
- `flutter analyze` : aucune erreur (uniquement des infos `withOpacity` préexistantes).
- La suite `flutter test` complète avait été lancée mais n'avait pas fini au moment du retour ; non confirmée.

## Known Stubs
Aucun.

## Self-Check: PASSED
