---
phase: 04-mode-offline
plan: 13
subsystem: search-screen
tags: [offline, search, riverpod, sync-banner]
requires: [04-05, 04-07, 04-09, 04-12]
provides:
  - SearchScreen en ConsumerStatefulWidget avec repli local et mention des 30 jours
affects: [04-16]
key-files:
  created: [test/search_offline_test.dart]
  modified: [lib/screens/search_screen.dart]
requirements: [OFFL-01, OFFL-03]
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 13: Recherche hors ligne Summary

La recherche fonctionne hors ligne sur la base locale avec la mention « résultats limités aux 30 derniers jours », y compris sans résultat (état neutre, jamais « Aucun rappel ne correspond »).

## Réalisé
- Un seul `_fetchResults` (appel unique à `RappelService.fetchRappels(local: ...)`) partagé par `_applyFiltersAndSearch` et `_performSearch`, plus `_showResults` pour l'affichage. Repli local ou erreur -> `reportRequestFailure()` ; seul un vrai HTTP 200 (ni erreur, ni apiError, ni fromLocal, ni cache frais) appelle `reportRequestSuccess()`.
- `OfflineLimitNotice` au-dessus du compteur quand `fromLocal` ; `OfflineEmptyState()` si local vide, `OfflineEmptyState(limitedTo30Days: false)` si cache SP ancien ou statut hors ligne.
- `SyncStatusBanner` en tête du corps ; suggestions avec repli sur les marques locales ; `OfflineImage` + `ImageUtils.firstImageUrl` (suppression de `_proxiedUrl`, `Image.network` et du parseur dupliqué).
- 9 tests widget (`test/search_offline_test.dart`) : local + mention, filtre de date seul, B4 (recherche et filtre), en ligne, cache SP frais (BL-1), suggestions, OfflineImage.

## Commits
- 9d1cf68 : feat(04-13) tâches 1 et 2 (même fichier, un seul commit)

## Deviations from Plan
**1. [Rule 1 - Bug] Overlay des suggestions** : `ListTile` dans un `Container` colore sous `Material` levait une assertion Flutter dès que les suggestions s'affichaient en test ; couleur déplacée sur le `Material`.

**2. Tâches 1 et 2 regroupées** dans un commit (modifications entrelacées dans le même fichier).

Note : `search_screen_test.dart` ne contient que des tests ignorés (skip), aucun override ajouté.

## Verification
`flutter test` complet : seul l'échec connu `widget_test.dart` (Counter smoke). `flutter analyze` sur les fichiers modifiés : aucun problème.

## Known Stubs
None.

## Self-Check: PASSED
