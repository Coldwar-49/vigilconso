---
phase: 07-syst-me-de-design
plan: 02
subsystem: design
tags: [font, inter, ofl, offline]
requires: [07-01]
provides: [police Inter embarquée, registerFontLicenses]
affects: [pubspec.yaml, lib/main.dart]
key-files:
  created: [assets/fonts/Inter-Regular.ttf, assets/fonts/Inter-Medium.ttf, assets/fonts/Inter-SemiBold.ttf, assets/fonts/Inter-Bold.ttf, assets/fonts/OFL.txt, lib/design/font_license.dart, test/design/font_assets_test.dart]
  modified: [pubspec.yaml, lib/main.dart]
requirements: [DSGN-03]
completed: 2026-12-06
---

# Phase 7 Plan 02: Police Inter embarquée Summary

Inter 4.1 (4 graisses statiques 400/500/600/700) embarquée et déclarée dans pubspec, licence SIL OFL enregistrée dans LicenseRegistry, sans aucune dépendance réseau.

Source : https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip (extras/ttf).

SHA-256 :
- Inter-Regular.ttf 40d692fce188e4471e2b3cba937be967878f631ad3ebbbdcd587687c7ebe0c82
- Inter-Medium.ttf 97ad806f526e41546d46365bb3a393145f75b7b1568913db74549ad8b8dba872
- Inter-SemiBold.ttf 78a843fade9d4612a5567302fb595b56976eb5fcebf4fea5a5912d638bafcde3
- Inter-Bold.ttf 288316099b1e0a47a4716d159098005eef7c0066921f34e3200393dbdb01947f

## Deviations from Plan

- Le worktree n'était pas basé sur le commit attendu : `git reset --hard 192421f` effectué comme demandé (a écarté une modification locale de `.claude/settings.local.json`).
- Les fichiers régénérés par `flutter pub get` (generated_plugin*) n'ont pas été commités.

## Verification

`flutter test test/design/font_assets_test.dart` : 5/5 OK ; `flutter analyze` : aucun problème. La suite complète n'a pas été lancée.

## Self-Check: PASSED
