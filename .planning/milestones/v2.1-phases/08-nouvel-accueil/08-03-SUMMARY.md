---
phase: 08-nouvel-accueil
plan: 03
subsystem: ui
tags: [flutter, sliver, sliver-persistent-header, accessibility, design-system]

requires:
  - phase: 07-systeme-de-design
    provides: tokens AppSpacing / AppRadius, SectionHeader, garde anti-styles
provides:
  - "HomeHeaderDelegate, HomeHeaderMetrics et kHomeMaxContentWidth (en-tête repliable, recherche épinglée, scan en suffixe)"
  - "AppMenu(iconColor:) et infobulle « Menu »"
  - "SectionHeader : action sous le titre sous 320 px ou au-delà d'une échelle de texte de 1,3"
affects: [08-07, 08-08]

tech-stack:
  added: []
  patterns:
    - "En-tête sliver à structure d'arbre constante, pour que le champ garde le focus au défilement"

key-files:
  created:
    - lib/widgets/home/home_header_delegate.dart
    - test/home_header_test.dart
    - test/design/section_header_wrap_test.dart
  modified:
    - lib/widgets/app_menu.dart
    - lib/design/widgets/section_header.dart

key-decisions:
  - "Le délégué transmet la saisie brute : trim, refus du vide, vidage du champ et ouverture des écrans restent à l'appelant (08-07)"

requirements-completed: [HOME-01, HOME-03]  # recopié du plan ; partiel, non coché dans REQUIREMENTS.md tant que 08-07 n'a pas monté l'en-tête

duration: 6min
completed: 2026-12-07
---

# Phase 8 Plan 03 : En-tête repliable de l'accueil Summary

**En-tête sliver autonome (140 / 64 à 100 %) avec recherche épinglée et scan en suffixe, et repli de l'action de SectionHeader sous le titre à petite largeur ou grand texte.**

## Performance

- **Duration:** environ 6 min
- **Started:** 2026-12-07T15:36:00Z
- **Completed:** 2026-12-07T15:42:00Z
- **Tasks:** 2
- **Files modified:** 5

## Accomplishments

- `HomeHeaderDelegate` : titre, menu et slogan s'estompent au défilement, ne reçoivent plus de toucher au-delà de 50 % ; la recherche reste visible et garde le focus.
- Barre d'état à icônes sombres en thème sombre ; plus de badge de version dans le nouvel en-tête.
- `SectionHeader` sans débordement à 288 px et à 200 %.

L'en-tête n'est pas encore monté : l'application affiche toujours l'ancien accueil jusqu'au plan 08-07. Rendu non vérifié sur appareil.

## Task Commits

1. **Task 1 : HomeHeaderDelegate et AppMenu(iconColor)** - `53a3c98` (test), `113db0b` (feat)
2. **Task 2 : repli de l'action de SectionHeader** - `65e4f6a` (test), `5814a77` (feat)

## Verification

- `flutter test test/home_header_test.dart test/design` : 142 tests passés.
- `flutter test` (suite complète) : 562 passés, 4 ignorés, aucun échec.
- `flutter analyze` : « No issues found! ».
- Critères `grep` des deux tâches : conformes.
- TDD : échec constaté avant implémentation (tâche 1 : compilation ; tâche 2 : tests 2 et 3). Les tests 1 et 4 de la tâche 2 passaient déjà : ils protègent le rendu existant.

## Decisions Made

Voir `key-decisions`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] `shouldRebuild` compare aussi `searchFocusNode`**
- **Found during:** Task 1
- **Issue:** le code du plan l'omettait ; un nouveau `FocusNode` n'aurait pas été pris en compte.
- **Fix:** comparaison ajoutée.
- **Files modified:** lib/widgets/home/home_header_delegate.dart
- **Committed in:** `113db0b`

---

**Total deviations:** 1 auto-fixed (1 bug).
**Impact on plan:** aucun changement de périmètre. Le test 3 vérifie en plus que le menu estompé n'est plus touchable (T-08-08).

## Issues Encountered

None

## Next Phase Readiness

- À faire en 08-07 : monter l'en-tête avec `_submitSearch` (trim et refus du vide, T-08-07) et l'ouverture de `BarcodeScannerPage`. Les vérités du plan sur ces deux comportements ne sont donc pas encore couvertes par un test.
- L'infobulle « Menu » s'applique à tous les écrans qui utilisent `AppMenu`.

## Self-Check: PASSED

Les trois fichiers créés existent et les quatre commits de tâche sont dans l'historique.
