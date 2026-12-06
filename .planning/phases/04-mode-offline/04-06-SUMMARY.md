---
phase: 04-mode-offline
plan: 06
subsystem: sync
tags: [offline, sync, http, drift, images]
requires: [04-02, 04-03, 04-05]
provides: [SyncService, SyncResult, isDisconnected, allowsImagePrefetch]
affects: [04-07, 04-09, 04-10, 04-16]
key-files:
  created:
    - lib/services/sync_service.dart
    - lib/utils/network_policy.dart
    - test/sync_service_test.dart
    - test/sync_live_test.dart
    - test/network_policy_test.dart
requirements: [OFFL-04, OFFL-02, OFFL-01]
completed: 2026-12-06
---

# Phase 4 Plan 06: SyncService Summary

Synchronisation de l'instantane 30 jours : deux telechargements `/exports/json` (espaces + gtin-trie) valides avant tout ecriture, remplacement en une transaction, retention des images et prefetch Wi-Fi non bloquant.

## Commits
- ead1975 : SyncService + tests
- 658da49 : network_policy + test live (LIVE_API=1)

## Points cles
- Single-flight statique pour la synchro et pour le prefetch (`_inFlight`, `_prefetchInFlight`).
- Echec (non-200, non-liste, vide, >20000, erreur gtin, reseau) : aucune ecriture, `lastSuccessAt` conserve ; `networkError` pour Socket/Timeout/ClientException.
- `SyncResult.imagePrefetch` : sync() rend la main avant les telechargements ; le runner de fond (04-10) doit l'attendre.
- Aucune dependance Riverpod/BuildContext/notification.
- `sync_live_test.dart` ignore sans `LIVE_API=1`.

## Deviations from Plan
None - plan executed exactly as written.

## Verification
`flutter test` (sync_service, network_policy, sync_live) : 21 passes, 1 ignore ; `flutter analyze` propre.

## Self-Check: PASSED
