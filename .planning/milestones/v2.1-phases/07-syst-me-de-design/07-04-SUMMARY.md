---
phase: 07-syst-me-de-design
plan: 04
subsystem: ui
tags: [flutter, design-system, risk-colors, app-card, shimmer, scan]
requires:
  - phase: 07-03
    provides: style_scan helper, AppCard/AppBadge/RiskBadge/AppButton
provides:
  - RappelCard migrée sur AppCard + AppBadge + RiskBadge
  - Squelettes thémés (plus de gris codés en dur)
  - ScanResultView sur RiskColors, barcode_scanner sur AppButton et tokens
  - Garde test/design/style_scan_cards_test.dart
affects: [07-05, phases 8-9]
key-files:
  created: [test/design/style_scan_cards_test.dart]
  modified: [lib/widgets/rappel_card.dart, lib/widgets/shimmer_loading.dart, lib/widgets/scan_result_view.dart, lib/screens/barcode_scanner.dart]
key-decisions:
  - "Couleur du scan pilotée uniquement par ScanOutcome (grave / faible / onSurfaceVariant)"
requirements-completed: [DSGN-01, DSGN-03, DSGN-04]
duration: 20min
completed: 2026-12-06
---

# Phase 7 Plan 04: Cartes et scan Summary

RappelCard, squelettes, résultat de scan et écran scanner migrés vers le système de design (AppCard/AppBadge/RiskBadge/AppButton, RiskColors, tokens), 0 style codé en dur dans les 4 fichiers.

## Tâches
1. RappelCard + shimmer + garde : 9ed3b1f
2. ScanResultView + barcode_scanner : 183a44d

## Deviations from Plan

**1. [Rule 3 - Blocage] Faux positif de la garde sur `context.riskColors.grave`**
- La regex `Colors\.…` matchait `riskColors.grave` ; solution : variable locale `rc` dans barcode_scanner.dart.
- Les cartes shimmer utilisent AppCard (la garde interdit `Card(`), avec `color: cs.surface`.

## Vérification
- Tests ciblés (6 plans + scanner_offline + garde) verts ; `flutter analyze` : 0 issue.

## Known Stubs
Aucun.

## Self-Check: PASSED
