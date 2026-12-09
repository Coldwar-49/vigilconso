---
phase: 07-syst-me-de-design
plan: 06
subsystem: ui
tags: [flutter, design-system, home, categories]
requires: [07-03]
provides:
  - Accueil et catégories migrés vers SectionHeader, AppCard, AppButton, AppBadge et AppColors.accent
affects: [07-07, 07-08]
key-files:
  modified:
    - lib/screens/home_screen.dart
    - lib/screens/categories_screen.dart
    - test/helpers/style_scan.dart
  created:
    - test/design/style_scan_home_test.dart
key-decisions:
  - "Tuiles de fonctionnalités et catégories colorées par AppColors.accent(index, brightness) : plus de rouge ni d'orange décoratif"
  - "Bandeau de nouvelles alertes en cs.primaryContainer (information, pas un risque)"
requirements-completed: [DSGN-01, DSGN-03, DSGN-04]
duration: 25min
completed: 2026-12-06
---

# Phase 7 Plan 06 : Accueil et catégories migrés vers le système de design

Accueil et écran des catégories sur composants partagés (SectionHeader, AppCard, AppButton, AppBadge), accents du thème et tokens de typographie, d'espacement et de rayon ; 0 violation de la garde style_scan.

## Réalisations
- Accueil : 3 SectionHeader (bleu, bleu, vert), bandeau bleu, carte Scanner en AppCard, badge `AppBadge(label: 'NOUVEAU')`, boutons AppButton (dont `loading: _isTogglingNotification`), grille de fonctionnalités sur accents, newsletter et squelette en AppCard.
- Catégories : couleurs retirées des maps, `AppColors.accent(index, brightness)`, AppCard.
- Garde `test/design/style_scan_home_test.dart` (2 tests) verte ; `flutter analyze` : 0 issue ; tests de l'accueil et `test/design` verts (139 tests).

## Commits
- 6822af4 : accueil + garde + correctif regex
- e9ee4b8 : catégories

## Deviations from Plan

**1. [Rule 3 - Blocage] Regex `couleur Material en dur` détectait `AppColors.accent`**
- Issue : `Colors\.` sans lookbehind faisait matcher `AppColors.accent(`, contradictoire avec l'exigence du plan.
- Fix : ajout de `(?<![A-Za-z_])` dans `test/helpers/style_scan.dart`.
- Commit : 6822af4

**2. [Rule 1 - Bug] Débordement de 3 px dans les cartes d'alertes**
- Issue : la typographie du thème (bodyMedium, padding sm) est plus haute que les anciens fontSize littéraux ; RenderFlex overflow dans `home_offline_test`.
- Fix : hauteur de carte `imageHeight + 80` portée à `+ 96` (dimension, non un espacement).
- Commit : 6822af4

## Issues Encountered
Aucun autre. Les fichiers `*generated_plugin*` régénérés n'ont pas été commités.

## Self-Check: PASSED
