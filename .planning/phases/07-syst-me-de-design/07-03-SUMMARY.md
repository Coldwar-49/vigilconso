---
phase: 07-syst-me-de-design
plan: 03
subsystem: design
tags: [flutter, shared-widgets, test-helpers, accessibility]
requires: [07-01]
provides:
  - AppCard, AppBadge, AppButton, SectionHeader, RiskBadge, AppChip
  - lib/design/design.dart (barrel)
  - test/helpers/pump_themed.dart, test/helpers/style_scan.dart
affects: [07-04, 07-05, 07-06, 07-07, 07-08, 07-09]
key-files:
  created:
    - lib/design/widgets/app_card.dart
    - lib/design/widgets/app_badge.dart
    - lib/design/widgets/app_button.dart
    - lib/design/widgets/section_header.dart
    - lib/design/widgets/risk_badge.dart
    - lib/design/widgets/app_chip.dart
    - lib/design/design.dart
    - test/helpers/pump_themed.dart
    - test/helpers/style_scan.dart
    - test/design/widgets_test.dart
    - test/design/style_scan_design_test.dart
requirements-completed: [DSGN-04, DSGN-01]
duration: 15min
completed: 2026-12-06
---

# Phase 7 Plan 03: Composants partagés et garde style_scan Summary

Six composants partagés stylés uniquement par le thème (carte douce, boutons Filled/Outlined/Text, puces FilterChip/Chip, badge de risque icône + texte + couleur RiskColors), un barrel `design.dart`, `pumpThemed` (clair/sombre/texte 130 %) et `style_scan` (EdgeInsets à parenthèses équilibrées, spacing/runSpacing, componentRules).

## Tâches
1. AppCard/AppBadge/AppButton/SectionHeader + pumpThemed : commit "feat(07-03): AppCard, AppBadge, AppButton, SectionHeader et pumpThemed"
2. RiskBadge/AppChip/barrel/style_scan : commit "feat(07-03): RiskBadge, AppChip, barrel design.dart et garde style_scan"

## Vérification
- `flutter test test/design` : vert (113 tests) ; `flutter analyze` : No issues found ; `flutter test` complet : 516 verts (4 ignorés préexistants).

## Deviations from Plan
- Tests et implémentation écrits ensemble dans un même commit par tâche (pas de commit RED séparé).
- Les tests Semantics utilisent `ensureSemantics()` avec dispose explicite, et un RegExp pour le libellé de la carte (le nœud est fusionné avec le contenu de l'InkWell).
- Le worktree a été réinitialisé sur la base 192421f demandée avant exécution.
- Fichiers `*generated_plugin*` modifiés par flutter pub get laissés hors commit.

## Known Stubs
Aucun.

## Self-Check: PASSED
