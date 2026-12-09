---
phase: 07-syst-me-de-design
plan: 07
subsystem: ui
tags: [flutter, design-system, risk-badge, app-card]
requires: [07-03]
provides:
  - Fiche détail, Favoris et liste par catégorie sur les composants partagés
  - Garde style_scan sur ces 3 fichiers
affects: [lib/screens/rappel_details_page.dart, lib/screens/favorites_screen.dart, lib/screens/rappel_screen.dart]
key-files:
  created: [test/design/style_scan_details_test.dart]
  modified: [lib/screens/rappel_details_page.dart, lib/screens/favorites_screen.dart, lib/screens/rappel_screen.dart]
decisions:
  - Cœur de favori en bleu de marque (cs.primary), le rouge reste réservé au risque grave et aux erreurs
metrics:
  tasks: 2
  completed: 2026-12-06
---

# Phase 7 Plan 07: Migration fiche détail, favoris, liste par catégorie

Fiche détail avec risques en `RiskBadge`, sections en `AppCard` + `SectionHeader` compact, bouton unique `AppButton` « Fiche officielle » ; Favoris (`AppCard`, `AppBadge`, `AppButton`) et liste par catégorie (`AppChip` de tri, `AppButton`) sans style codé en dur.

## Tâches

1. Fiche détail + garde style_scan : commit (feat 07-07, fiche détail).
2. Favoris + liste par catégorie : commit (feat 07-07, favoris et liste).

## Deviations from Plan

Aucune dérive fonctionnelle. Les cartes « Informations produit » et « Informations complémentaires » passent par `_buildSectionCard` (SectionHeader compact). Les cartes risque et consignes restent des `AppCard` colorées avec leur en-tête existant.

## Vérification

- `flutter test` : style_scan_details, favorites_offline, rappel_details_widget, rappel_details_page_states, favorites_shimmer, offline_first_launch, rappel_list_screen_states, rappel_list_freshness : tous verts.
- `flutter analyze` : No issues found.
- Les fichiers `generated_plugin*` régénérés n'ont pas été commités.

## Known Stubs

Aucun.

## Self-Check: PASSED
