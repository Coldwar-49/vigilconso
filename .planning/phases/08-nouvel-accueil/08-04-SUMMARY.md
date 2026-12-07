---
phase: 08-nouvel-accueil
plan: 04
subsystem: ui
tags: [flutter, widgets, accueil, categories, notifications]

requires:
  - phase: 07-syst-me-de-design
    provides: AppCard, AppButton, AppBadge, SectionHeader, tokens
  - phase: 08-nouvel-accueil (08-03)
    provides: repli de l'action de SectionHeader quand la place manque
provides:
  - LatestAlertCard (carte horizontale d'une dernière alerte)
  - CategoriesRow (rangée compacte défilante)
  - categoryIconFor(String key)
  - NotificationsCard (activation seule)
affects: [08-06, 08-07]

tech-stack:
  added: []
  patterns:
    - "Blocs d'accueil sans provider propre : données et actions passées par le constructeur"

key-files:
  created:
    - lib/widgets/home/latest_alert_card.dart
    - lib/widgets/home/categories_row.dart
    - lib/widgets/home/category_icons.dart
    - lib/widgets/home/notifications_card.dart
    - test/home_blocks_test.dart
  modified: []

key-decisions:
  - "categories_screen.dart n'est pas refactoré : ses icônes (restaurant, sports_basketball) diffèrent de categoryIconFor"
  - "HOME-02 reste Pending dans REQUIREMENTS.md jusqu'à l'assemblage de l'accueil (08-07)"

patterns-established:
  - "Vignette sans image : icône seule avec semanticLabel, jamais de texte"

requirements-completed: [HOME-02]

duration: 8min
completed: 2026-12-07
---

# Phase 8 Plan 4: Blocs de présentation de l'accueil Summary

**Carte horizontale des dernières alertes (vignette 80 x 80, badge « NOUVEAU » sur 7 jours), rangée compacte des catégories, table d'icônes et carte d'activation des notifications, pas encore branchées sur l'accueil**

## Performance

- **Duration:** environ 8 min
- **Completed:** 2026-12-07
- **Tasks:** 2
- **Files:** 5 créés

## Task Commits

1. **Tâche 1 : LatestAlertCard** - `c82b09a` (test, RED), `76ad7c9` (feat, GREEN)
2. **Tâche 2 : CategoriesRow, categoryIconFor, NotificationsCard** - `dcd29af` (test, RED), `9b2f971` (feat, GREEN)

## Verification

- `flutter test test/home_blocks_test.dart test/design` : 149 tests réussis
- `flutter test` (suite complète) : 577 réussis, 4 ignorés, 0 échec
- `flutter analyze` : No issues found!
- Les critères `grep` des deux tâches sont conformes

## Deviations from Plan

Aucune modification du code prévu. Deux ajustements dans les tests :

**1. [Rule 1 - Bug de test] Libellé sémantique recherché par expression régulière**
- **Found during:** Tâche 1
- **Issue:** `find.bySemanticsLabel('Image indisponible')` ne trouve rien : le libellé de l'icône est fusionné avec celui de la carte cliquable
- **Fix:** `find.bySemanticsLabel(RegExp('Image indisponible'))`, toujours avec un seul résultat attendu
- **Committed in:** `76ad7c9`

**2. [Rule 1 - Bug de test] NotificationsCard testée dans une zone défilante**
- **Found during:** Tâche 2
- **Issue:** à 320 px et 200 %, la carte dépassait de 76 px la hauteur de la surface de test
- **Fix:** `SingleChildScrollView` dans le test, comme dans la page d'accueil ; la largeur reste fixée à 320 px
- **Committed in:** `9b2f971`

## Issues Encountered

None.

## Next Phase Readiness

- Les quatre blocs sont prêts pour l'assemblage par 08-07 ; `home_screen.dart` est inchangé.
- `CategoriesRow` à 320 px / 200 % reste à vérifier dans 08-07, tâche 2, comme prévu au plan.
- `LatestAlertCard` attend un rappel normalisé par `Rappel.fromJson(m).toJson()`.

## Self-Check: PASSED

Les 5 fichiers existent et les commits `c82b09a`, `76ad7c9`, `dcd29af`, `9b2f971` sont dans l'historique.
