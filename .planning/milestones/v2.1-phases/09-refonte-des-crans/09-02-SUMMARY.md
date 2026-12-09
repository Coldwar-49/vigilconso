---
phase: 09-refonte-des-crans
plan: 02
subsystem: ui
tags: [flutter, design-system, accessibilite]

requires:
  - phase: 08-nouvel-accueil
    provides: LatestAlertCard et sa géométrie (vignette 80)
provides:
  - RappelCardLayout, géométrie commune des cartes de rappel
  - RappelCard avec trailing (action 48 x 48) et now
  - RappelCardShimmer à la géométrie de la carte
affects: [09-04, 09-05, 09-07]

tech-stack:
  added: []
  patterns:
    - "Carte de rappel : RappelCard ou RappelCardLayout, jamais de variante locale"
    - "RappelCard n'a pas de marge : l'écart entre cartes vient de la liste"

key-files:
  created:
    - test/rappel_card_layout_test.dart
  modified:
    - lib/widgets/rappel_card.dart
    - lib/widgets/home/latest_alert_card.dart
    - lib/widgets/shimmer_loading.dart

key-decisions:
  - "Une seule mise en page RappelCardLayout ; RappelCard et LatestAlertCard ne font que préparer les données"
  - "SCRN-01 et SCRN-03 restent Pending jusqu'aux écrans"

requirements-completed: []  # SCRN-01 et SCRN-03 : carte livrée, écrans dans les plans suivants

duration: 5min
completed: 2026-12-07
---

# Phase 9 Plan 02: Carte de rappel partagée Summary

**RappelCardLayout (vignette 80 à gauche, texte, action facultative) sert les listes et l'accueil, et le squelette de chargement adopte la même géométrie**

## Performance

- **Duration:** environ 5 min
- **Completed:** 2026-12-07
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments
- Les cartes des listes ont la géométrie de l'accueil, avec date dd/MM/yyyy, badges, catégorie et risque.
- La carte de l'accueil garde son contenu ; les tests de `home_blocks_test.dart` passent sans modification.
- L'effet de brillance du squelette ne porte plus que sur le contenu de la carte.

## Task Commits

1. **Tâche 1 : RappelCardLayout** - `88b3e5e` (test), `6928318` (feat)
2. **Tâche 2 : RappelCardShimmer** - `eadad2f` (test), `902118f` (feat)

## Verification

- `flutter test` : 669 réussis, 4 ignorés, 0 échec.
- `flutter analyze` : 0 issue.
- Critères `grep` des deux tâches : conformes.
- Aucun contrôle visuel sur appareil.

## Decisions Made
Aucune au-delà du plan.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
Aucun.

## Next Phase Readiness
- `RappelCard` passe à une marge nulle, comme prévu par le plan : d'ici les plans 09-04 à 09-07, les cartes des listes qui n'ajoutent pas d'écart se touchent.

## Self-Check: PASSED
- Fichiers présents et commits `88b3e5e`, `6928318`, `eadad2f`, `902118f` dans l'historique.
