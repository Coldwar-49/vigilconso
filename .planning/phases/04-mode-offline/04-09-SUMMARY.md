---
phase: 04-mode-offline
plan: 09
subsystem: sync
tags: [riverpod, connectivity_plus, sync, offline]
requires: [04-04, 04-06]
provides:
  - SyncController / syncControllerProvider / syncServiceProvider
  - ConnectivitySource / connectivitySourceProvider
  - SyncTriggerHost, SyncStatusBanner
  - offlineTestOverrides / FakeSyncController / FakeConnectivity (test helpers)
affects: [04-10, 04-11, 04-12, 04-13, 04-14, 04-15]
tech-stack:
  added: [fake_async (dev)]
  patterns: [Notifier with single-flight, debounce of connected transition only]
key-files:
  created:
    - lib/providers/connectivity_provider.dart
    - lib/providers/sync_provider.dart
    - lib/widgets/sync_trigger_host.dart
    - lib/widgets/sync_status_banner.dart
    - test/helpers/fake_connectivity.dart
    - test/helpers/offline_overrides.dart
    - test/sync_triggers_test.dart
  modified: [pubspec.yaml, pubspec.lock]
key-decisions:
  - "Reconnect 30 s minimum interval implemented with a cooldown Timer (testable under fakeAsync) instead of DateTime comparison"
  - "fake_async added as explicit dev dependency (was transitive) for debounce tests"
requirements-completed: [OFFL-02, OFFL-03]
duration: ~25 min
completed: 2026-12-06
---

# Phase 4 Plan 09: Orchestration de la sync au premier plan Summary

SyncController (Notifier<SyncStatus>) avec throttle 5 min, single-flight, garde Wi-Fi pour le prefetch, resync à la reconnexion (none appliqué immédiatement, transition connectée débouncée 2 s, intervalle mini 30 s), plus SyncTriggerHost (lancement/reprise) et SyncStatusBanner.

## Tâches

1. Abstraction connectivité + SyncController : `df16eb2`
2. SyncTriggerHost, SyncStatusBanner, overrides de test : `538c71c`

## Vérification

`flutter test test/sync_triggers_test.dart` : 23 tests OK. `flutter analyze` propre sur les fichiers du plan.

## Deviations from Plan

**1. [Rule 3 - Blocking] fake_async ajouté en dev_dependency** : `fakeAsync` n'est pas exporté par flutter_test ; déjà présent en transitif, déclaré explicitement (pubspec.yaml/lock).

**2. [Rule 3] Test helper** : `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true` dans `offlineTestOverrides` pour éviter le bruit de warnings drift.

Les tests de SyncController utilisent un faux LocalRappelStore (lastSuccessAt/isEmpty surchargés) plutôt qu'une vraie base pour rester compatibles avec fakeAsync.

## Known Stubs

Aucun.

## Self-Check: PASSED
