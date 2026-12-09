---
phase: 07-syst-me-de-design
plan: 01
subsystem: design
tags: [flutter, theme, design-tokens, material3, accessibility]
requires: []
provides:
  - AppColors, AppSpacing, AppRadius, AppTypography, AppTheme.light/dark
  - RiskLevel, RiskColors (ThemeExtension), context.riskColors
affects: [07-02, 07-03, 07-04, 07-05, 07-06, 07-07, 07-08, 07-09]
tech-stack:
  added: []
  patterns: [ThemeExtension pour les couleurs de risque, theme unique via _build]
key-files:
  created:
    - lib/design/tokens/app_colors.dart
    - lib/design/tokens/app_spacing.dart
    - lib/design/app_typography.dart
    - lib/design/app_theme.dart
    - lib/design/risk.dart
    - test/design/risk_test.dart
    - test/design/app_theme_test.dart
    - test/design/contrast_test.dart
  modified:
    - lib/main.dart
key-decisions:
  - "Repli context.riskColors (?? light/dark) plutôt que ! pour ne pas casser les tests sans AppTheme"
  - "Micro-textes 9-10 px remontés à 11 px (échelle typographique)"
requirements-completed: [DSGN-01, DSGN-02, DSGN-03]
duration: 20min
completed: 2026-12-06
---

# Phase 7 Plan 01: Fondation du système de design Summary

Tokens (palette bleu profond/vert, espacements, rayons), échelle Inter 11 px min, risque centralisé (RiskLevel + RiskColors) et thèmes clair/bleu nuit construits par `_build`, branchés dans main.dart.

## Tâches
1. Palette + risque : 296500a
2. Tokens, typographie, AppTheme + tests thème/contraste : commit "tokens, typographie Inter et AppTheme" (2e commit de la branche)
3. Branchement main.dart : 3e commit (`feat(07-01): brancher AppTheme dans main.dart`)

## Vérification
- `flutter test test/design` : 26 tests verts ; contrastes >= 4.5 en clair et sombre, tous couples valides sans ajustement de teinte.
- `flutter analyze` : No issues found.
- `flutter test` complet : 429 verts (4 ignorés préexistants).

## Deviations from Plan
Aucune : plan exécuté tel qu'écrit. Les fichiers `*generated_plugin*` modifiés par flutter pub get ont volontairement été laissés hors commit.

## Known Stubs
Aucun.

## Self-Check: PASSED
