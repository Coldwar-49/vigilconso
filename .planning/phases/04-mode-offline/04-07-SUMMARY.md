---
phase: 04-mode-offline
plan: 07
subsystem: data-access
tags: [offline, fallback, drift, riverpod, B1]
requires: [04-02, 04-03]
provides:
  - "RappelService network-first with local drift fallback (fromLocal flag)"
  - "filFromLocalProvider (consumed by 04-12)"
affects: [04-12]
key-files:
  created: [test/offline_fallback_test.dart]
  modified:
    - lib/services/rappel_service.dart
    - lib/providers/rappel_provider.dart
    - lib/providers/mes_alertes_provider.dart
    - test/rappel_list_freshness_test.dart
    - test/phase3_gaps_test.dart
key-decisions:
  - "Fallback order: network, drift snapshot, legacy SP cache (plain listing only), error"
  - "SP 5-minute cache only for plain listings (no query, no dates)"
metrics:
  completed: 2026-12-06
  tasks: 2
---

# Phase 4 Plan 07: Network-first RappelService with local fallback Summary

RappelService reads the network first and falls back to the local drift snapshot (filtered for search/dates), then to the legacy SP cache for plain listings; B1 search bug fixed; the Fil exposes its source via `filFromLocalProvider`.

## Accomplishments
- B1: search clause is now `libelle / modeles_ou_references / marque_produit like`. Live check of this clause against the API: **HTTP 200**.
- `fetchRappels(local:)` adds `fromLocal`; filtered requests never return the unfiltered category cache (Point 5); local failures are swallowed (T-04-24).
- `fetchSubscribedRappels(local:, onSource:)`, `fetchLatestRappels(local:)`, `fetchSuggestions(local:)` fall back to local data.
- `RappelNotifier` and `alertesRappelsProvider` pass `localRappelStoreProvider`; `FilSourceNotifier` / `filFromLocalProvider` added; stale-request guard and provider types unchanged.

## Commits
- 8c19197: network-first RappelService, B1 fix, tests
- 4a25fac: provider wiring, Phase 3 tests overridden with in-memory store

## Deviations from Plan
Minor: added `await` on a returned Future inside a try block (analyzer warning). Otherwise none.

## Verification
`flutter test` on offline_fallback, rappel_list_freshness, search_screen, services, mes_alertes_provider, rappel_provider, mes_alertes_screen, phase3_gaps: all pass. `flutter analyze lib/services lib/providers`: clean. drift "multiple databases" warnings in test output are harmless noise.

## Known Stubs
None. `SyncController.reportRequestFailure()` is wired in 04-12 as planned.

## Self-Check: PASSED
