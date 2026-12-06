---
phase: 06-tests-qualit-finale
plan: 02
subsystem: tests
tags: [flutter, widget-test, riverpod, loading, error, data]
requires: []
provides:
  - "Tests loading/error/data de HomeScreen et RappelListScreen"
  - "Tests data/minimal/favori de RappelDetailsPage"
affects: [test]
tech-stack:
  added: []
  patterns: ["notifier factice avec refresh surchargé", "ProviderScope(retry: null) pour l'état error stable"]
key-files:
  created:
    - test/home_screen_states_test.dart
    - test/rappel_list_screen_states_test.dart
    - test/rappel_details_page_states_test.dart
  modified: []
key-decisions:
  - "Riverpod 3 relance automatiquement un build en erreur : retry désactivé dans les tests error"
requirements-completed: [TECH-12]
metrics:
  duration: 15min
  completed: 2026-12-06
---

# Phase 6 Plan 02: Tests des états des écrans principaux Summary

Tests widget loading/error/data pour HomeScreen et RappelListScreen, et data/minimal/favori pour RappelDetailsPage, sans modifier lib/.

## Commits
- 8f36bcd : HomeScreen (6 tests, 2 tailles)
- 4e8df1e : RappelListScreen (4 tests)
- 3a0aeb7 : RappelDetailsPage (8 tests)

## Deviations from Plan

**1. [Rule 3 - Blocage] Retry automatique Riverpod 3** : un build en erreur repasse en loading après 200 ms, le bouton Réessayer n'apparaissait pas. Ajout de `retry: (_, __) => null` au ProviderScope du test error.

**2. [Rule 3] Shimmers de RappelListScreen** : la ListView paresseuse n'en construit que 4 à 800x600. Vue de test portée à 800x3000 pour vérifier les 6.

**3. Favori initial** : l'état « non favori » s'observe juste après `pumpWidget` (un `pump()` supplémentaire suffit déjà à résoudre le favori avec les prefs mockées).

Constatations : l'état error de HomeScreen est provoqué par `last_seen_alert_date` de type int (TypeError attrapé) ; la map vide ne lève aucune exception dans RappelDetailsPage. A1 documentée en en-tête du test.

## Known Stubs
Aucun.

## Self-Check: PASSED
Trois fichiers de test présents, commits 8f36bcd, 4e8df1e, 3a0aeb7 existent, `git status --short lib` vide.
