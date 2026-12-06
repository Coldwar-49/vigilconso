---
phase: 04-mode-offline
plan: 02
subsystem: data
tags: [drift, sqlite, offline, gtin]
requires: ["04-01"]
provides:
  - AppDatabase (schemaVersion 1: recalls, recall_gtins, sync_state)
  - LocalRappelStore + appDatabaseProvider + localRappelStoreProvider
  - normalizeGtin
affects: [04-06, 04-07, 04-08, 04-09, 04-10, 04-11, 04-13]
tech-stack:
  added: []
  patterns: [snapshot replace in one transaction, Dart-side filtering of ~260 rows]
key-files:
  created:
    - build.yaml
    - lib/data/app_database.dart
    - lib/data/app_database.g.dart
    - lib/data/local_rappel_store.dart
    - lib/utils/gtin.dart
    - drift_schemas/vigilconso/drift_schema_v1.json
    - test/helpers/test_database.dart
    - test/app_database_test.dart
    - test/local_rappel_store_test.dart
    - test/gtin_test.dart
  modified:
    - lib/utils/constants.dart
key-decisions:
  - "Generated app_database.g.dart committed so the web deploy (no build_runner) still builds"
  - "Filtering done in Dart with existing helpers; no hand-built SQL"
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 02: Base drift et LocalRappelStore Summary

Base SQLite drift (3 tables, raw API record kept) avec LocalRappelStore (categorie, recherche, abonnements, GTIN, marques, remplacement atomique de l'instantane) et normaliseur GTIN.

## Tasks
1. Schema drift, connexion, code genere, baseline de migration: c5ddc5e
2. LocalRappelStore + normalizeGtin (tests): 23c8a28

## Verification
- `flutter test` sur app_database_test, gtin_test, local_rappel_store_test : 16 tests OK
- `flutter analyze lib/data lib/utils test/helpers` : aucun probleme
- `git check-ignore` sur le .g.dart : non ignore; aucun customStatement/customSelect

## Deviations from Plan

- [Rule 1 - Bug] `Recalls.id` (integer PK) genere un `Value<int>` dans le companion : usage de `Value(id)` au lieu de `id` brut (code et test).
- `_pragmas` prend un parametre `dynamic` (evite d'importer sqlite3 directement, non declare dans pubspec).
- `make-migrations` a cree des dossiers vides `test/drift/vigilconso/generated` (non suivis par git, aucun test genere).
- `gsd-tools state advance-plan` n'a pas pu parser STATE.md ; frontmatter STATE.md mis a jour a la main.

## Known Stubs
None.

## Self-Check: PASSED
