---
phase: 04-mode-offline
plan: 03
subsystem: data
tags: [favorites, rappel-model, bugfix]
requires: ["04-01"]
provides:
  - Rappel.raw + toJson complet (B4)
  - FavoritesService.favoriteKey (B3)
affects: [04-08, 04-14]
key-files:
  modified:
    - lib/models/rappel.dart
    - lib/services/favorites_service.dart
    - lib/screens/rappel_details_page.dart
    - lib/screens/favorites_screen.dart
    - test/rappel_model_test.dart
  created:
    - test/favorites_key_test.dart
key-decisions:
  - "toJson renvoie raw + id/libelle substitues; map 17 cles conservee si raw vide"
  - "ReadStatusService inchange (cle libelle)"
requirements-completed: [OFFL-01]
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 03: Correction B3/B4 (favoris et Rappel.toJson) Summary

Rappel conserve l'enregistrement brut de l'API (toJson sans perte de champ) et une seule fonction `favoriteKey` sert a l'ajout, au coeur, a la suppression et a "Tout supprimer".

## Tasks
1. Rappel.raw + toJson (B4): 1538c71
2. favoriteKey unique (B3) + appelants + tests: bef8716

## Verification
- 26 tests OK (rappel_model, favorites_key, favorites_race, favorites_provider, favorites_shimmer, rappel_details_widget)
- Favoris anciens sans id ou avec id 0 charges, affiches et supprimables (teste)

## Deviations from Plan
None - plan executed as written. Les helpers de service convertissent les entrees stockees via `Map.from` par securite.

## Known Stubs
None.

## Self-Check: PASSED
