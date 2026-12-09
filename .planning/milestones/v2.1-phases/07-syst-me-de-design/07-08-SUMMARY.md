---
phase: 07-syst-me-de-design
plan: 08
subsystem: ui
tags: [flutter, design-system, tokens, migration]
requires: [07-03]
provides:
  - Onboarding, contact, À propos, alertes et widgets d'état migrés vers tokens et composants partagés
  - Garde test/design/style_scan_misc_test.dart sur 10 fichiers
affects: [phase-9, phase-10]
key-files:
  modified:
    - lib/screens/onboarding_screen.dart
    - lib/screens/contact_screen.dart
    - lib/screens/about_screen.dart
    - lib/screens/alertes_screen.dart
    - lib/screens/mes_alertes_screen.dart
    - lib/widgets/first_launch_offline_view.dart
    - lib/widgets/offline_empty_state.dart
    - lib/widgets/sync_status_bar.dart
    - lib/widgets/offline_image.dart
    - lib/widgets/app_menu.dart
    - test/helpers/style_scan.dart
  created:
    - test/design/style_scan_misc_test.dart
requirements-completed: [DSGN-01, DSGN-03, DSGN-04]
completed: 2026-12-06
---

# Phase 7 Plan 08: écrans restants et widgets d'état Summary

Onboarding (accentIndex 0/1/2 via AppColors.accent, plus de rouge de marque), contact (AppCard, AppButton `loading: _isSending`, succès `secondaryContainer`, erreur `errorContainer`), À propos (SectionHeader, tokens), alertes (AppChip, AppButton) et petits widgets d'état sur tokens ; 0 style codé en dur dans les 10 fichiers.

## Commits
- Tâche 1 : onboarding, contact, À propos + garde (+ correctif style_scan)
- Tâche 2 : alertes, mes alertes, widgets d'état

## Deviations from Plan

**1. [Rule 1 - Bug] Faux positif de la garde style_scan sur `AppColors.accent`**
- **Issue :** la regex `Colors\.…` matchait `AppColors.accent` (requis par le plan pour l'onboarding).
- **Fix :** lookbehind `(?<![A-Za-z_])` ajouté dans `test/helpers/style_scan.dart`.

## Verification
`flutter analyze` : 0 issue. Tests verts : style_scan_misc, about_screen_contact, contact_service, alertes_screen, mes_alertes_screen, sync_status_bar, offline_first_launch, list_fil_status, image_store.

## Known Stubs
None.

## Self-Check: PASSED
