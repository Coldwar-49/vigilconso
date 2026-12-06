---
phase: 04-mode-offline
plan: 12
subsystem: list-and-fil-screens
tags: [offline, sync, riverpod, banner]
requires: [04-07, 04-09, 04-11]
provides:
  - listFromLocalProvider / listFromDriftProvider (remplacent isFromCacheProvider)
  - OfflineLimitNotice / OfflineEmptyState (réutilisables par 04-13)
  - Liste et Fil avec bandeau unique, sync forcée, rechargement après sync
affects: [04-13, 04-16]
key-files:
  created: [lib/widgets/offline_empty_state.dart, test/list_fil_status_test.dart]
  modified: [lib/providers/rappel_provider.dart, lib/screens/rappel_screen.dart, lib/screens/mes_alertes_screen.dart, test/rappel_provider_test.dart, test/rappel_card_refresh_test.dart, test/rappel_list_freshness_test.dart, test/mes_alertes_screen_test.dart, test/alertes_screen_test.dart, test/offline_first_launch_test.dart]
  deleted: [lib/widgets/cache_indicator.dart, test/cache_indicator_test.dart]
requirements: [OFFL-01, OFFL-03]
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 12: Liste et Fil hors ligne Summary

`CacheIndicator` est remplacé par `SyncStatusBanner` sur la liste des rappels et le Fil, avec sync forcée au tirer-pour-actualiser, rechargement automatique après une sync réussie et états vides hors ligne qui ne disent jamais « Aucun rappel ».

## Tasks
1. Liste (4502d71) : `_fetch` classe le résultat (failed = error/apiError/fromLocal ; cache frais SP = aucun appel au contrôleur ; vrai 200 = seul appelant de `reportRequestSuccess`), `ref.listen(lastSuccessAt)` recharge `widget.categoryKey`, `OfflineLimitNotice` seulement pour drift, `OfflineEmptyState(limitedTo30Days: false)` pour cache SP/hors ligne.
2. Fil (c285cf5) : `Column(SyncStatusBanner, OfflineLimitNotice?, Expanded(PullToRefresh))`, `ref.listen(filFromLocalProvider)` -> `reportRequestFailure/Success`, invalidation sur nouvelle sync, `FirstLaunchOfflineView` si `needsFirstSync` (sous-onglet Fil seul).

## Deviations from Plan

**1. [Rule 1 - Régression de test] test/offline_first_launch_test.dart** : l'ancienne assertion « Alertes jamais bloqué » contredisait B5 (le sous-onglet Fil affiche désormais la vue D-08). Mise à jour : la vue D-08 apparaît dans Alertes/Fil, l'onglet Abonnements reste sélectionnable.

**2. Noms des compteurs** : FakeSyncController expose `requestFailures` / `requestSuccesses` (pas `reportFailureCount`) ; tests écrits en conséquence.

## Verification
- `flutter test` complet : seule l'échec connu `widget_test.dart` (Counter smoke) subsiste. `flutter analyze lib test` : uniquement des infos préexistantes (withOpacity, super parameter).

## Known Stubs
None.

## Self-Check: PASSED
