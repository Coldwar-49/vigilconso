---
phase: 04-mode-offline
plan: 11
subsystem: app-shell
tags: [offline, sync, home, riverpod]
requires: [04-04, 04-05, 04-07, 04-09, 04-10]
provides:
  - Startup init (fr_FR dates, BackgroundSync.register, SyncTriggerHost on both paths)
  - D-08 first-launch gate in MainScreen
  - DB-first home with sync banner and forced sync
affects: [04-12, 04-16]
tech-stack:
  patterns: [ConsumerStatefulWidget shell, ref.listen on lastSuccessAt]
key-files:
  modified: [lib/main.dart, lib/screens/main_screen.dart, lib/screens/home_screen.dart, test/home_screen_loading_test.dart, test/offline_first_launch_test.dart]
  created: [test/home_offline_test.dart]
requirements: [OFFL-01, OFFL-02, OFFL-03]
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 11: App shell et accueil hors ligne Summary

Câblage de la couche offline : init au démarrage (dates fr_FR, tâche de fond mobile, SyncTriggerHost dans MaterialApp.builder), gate D-08 par onglet et accueil lu en priorité depuis la base locale avec bandeau de sync et sync forcée.

## Tasks
1. Shell (60541fc) : `main.dart` init + `SyncTriggerHost` (sync jamais attendue), `MainScreen` en ConsumerStatefulWidget ; Accueil/Rappels/Scanner remplacés par `FirstLaunchOfflineView` seulement si `needsFirstSync`; Favoris et Alertes jamais bloqués.
2. Accueil (cd730f5) : `local.latest(5)` puis repli API, `ref.listen` sur `lastSuccessAt`, `_sessionLastSeen` (le compteur de nouvelles alertes survit au rechargement), `SyncStatusBanner`, pull-to-refresh et Rafraîchir = `sync(force: true)`, `OfflineImage` à la place de `Image.network`.

## Tests
offline_first_launch (incl. B5 et cache hérité), home_screen_loading, home_offline : tous verts. Suite complète : seul échec = `widget_test.dart` Counter (connu, pré-existant).

## Deviations from Plan
Mineure : paramètre inutilisé `forceRefresh` retiré de `_loadLatestRappels` (warning analyze). Les tests appellent `initializeDateFormatting('fr_FR')` en setUpAll (le bandeau formate des dates). Scanner : channels permission_handler et mobile_scanner mockés, onglet Scanner construit sans problème.

## Known Stubs
Aucun.

## Self-Check: PASSED
Commits 60541fc et cd730f5 présents ; fichiers créés présents.
