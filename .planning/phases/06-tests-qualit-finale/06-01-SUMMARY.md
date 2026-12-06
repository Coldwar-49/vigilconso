---
phase: 06-tests-qualit-finale
plan: 01
subsystem: tests
tags: [tests, rappel_service, favorites_service, http-mock]
requires: []
provides:
  - Tests unitaires RappelService (HTTP, cache, parseDate)
  - Tests unitaires FavoritesService
affects: [06-03]
tech-stack:
  added: []
  patterns: [http.runWithClient + MockClient, SharedPreferences.setMockInitialValues]
key-files:
  created:
    - test/rappel_service_http_test.dart
    - test/favorites_service_test.dart
  deleted:
    - test/widget_test.dart
decisions:
  - "JSON corrompu dans getFavorites : FormatException non gérée, documentée par un test, non corrigée (reprise par 06-03)"
metrics:
  tests-added: 22
  completed: 2026-12-06
---

# Phase 6 Plan 01: tests unitaires services et suppression du test factice

14 tests RappelService (erreurs 500/404, JSON invalide, exception réseau, cache, repli, parseDate) et 8 tests FavoritesService, plus suppression de widget_test.dart (TECH-11, TECH-13).

## Commits
- b41d4fa : tests RappelService
- c1ae3ad : tests FavoritesService
- ee45c4d : suppression de test/widget_test.dart

## Constats
- parseDate('31/13/2026') renvoie DateTime(2026, 13, 31) (normalisation, soit 31 janvier 2027) : comportement actuel verrouillé par un test.
- Fragilité pour 06-03 : `FavoritesService.getFavorites` ne gère pas le JSON corrompu (FormatException propagée). Non corrigée, hors périmètre.

## Deviations from Plan
Aucune. Les tâches ont été commitées individuellement (la mention "aucun commit" du plan est contredite par la consigne d'exécution). lib/ non modifié.

## Self-Check: PASSED
