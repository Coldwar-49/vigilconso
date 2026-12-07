---
phase: 08-nouvel-accueil
plan: 07
subsystem: ui
tags: [flutter, riverpod, sliver, accessibility, offline]

requires:
  - phase: 08-03
    provides: HomeHeaderDelegate, HomeHeaderMetrics, kHomeMaxContentWidth
  - phase: 08-04
    provides: LatestAlertCard, CategoriesRow, NotificationsCard
  - phase: 08-05
    provides: notificationsProvider
  - phase: 08-06
    provides: FollowSummarySection, followRappelsProvider
provides:
  - "Nouvel accueil assemblé (CustomScrollView, recherche épinglée, blocs D-04)"
affects: [08-08, 09]

tech-stack:
  added: []
  patterns:
    - "Un bloc qui charge des données dans une SliverList est maintenu monté (AutomaticKeepAliveClientMixin)"
    - "Seul le dernier chargement demandé met l'écran à jour (compteur de génération)"

key-files:
  created: []
  modified:
    - lib/screens/home_screen.dart
    - test/home_offline_test.dart
    - test/home_screen_states_test.dart
    - test/home_screen_loading_test.dart

key-decisions:
  - "Actualiser l'accueil relance les suivis même si la synchro échoue, et relit abonnements et lus s'ils sont en erreur"
  - "La section des suivis reste montée pendant le défilement"

requirements-completed: [HOME-01, HOME-02, HOME-03, HOME-04]

duration: 8min
completed: 2026-12-07
---

# Phase 8 Plan 07 : Assemblage du nouvel accueil Summary

**Accueil en CustomScrollView : recherche et scan épinglés, suivis, 5 dernières alertes en cartes, catégories et carte de notifications ; carrousel, bandeau de dernière visite et grille de fonctionnalités supprimés**

## Performance

- **Duration:** environ 8 min
- **Completed:** 2026-12-07
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- Une erreur des dernières alertes reste dans leur bloc ; recherche, scan, suivis et catégories restent utilisables.
- Tirer vers le bas et « Rafraîchir » rétablissent des compteurs ou des abonnements en erreur, même sans synchro réussie.
- L'état des notifications vient de `notificationsProvider` ; la bascule locale est supprimée.

## Task Commits

1. **Tâche 1 : réécriture de HomeScreen** - `1f8b0bc` (feat), `5cfd1a4` (fix)
2. **Tâche 2 : tests d'accueil** - `6a690bd` (test)

## Vérification

- `flutter test` (suite complète) : 624 réussis, 4 ignorés, 0 échec.
- Commande ciblée du plan (accueil, premier lancement, navigation, design) : 172 réussis.
- `flutter analyze` : « No issues found! ».
- Critères `grep` des deux tâches : conformes.
- Non vérifié : rendu visuel et comportement sur appareil ou navigateur.

## Decisions Made

Voir `key-decisions`.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Suivis rechargés en remontant la page**
- **Found during:** Task 2
- **Issue:** la `SliverList` détruisait la section hors de la vue ; les requêtes par suivi repartaient au retour.
- **Fix:** enveloppe `_KeepAlive` autour de la section.
- **Verification:** test « défiler puis remonter ne recharge pas les suivis », en échec avant (2 requêtes au lieu de 1), vert après.
- **Committed in:** `5cfd1a4`

**2. [Rule 1 - Bug] Chargements concurrents des dernières alertes**
- **Found during:** Task 1
- **Issue:** une synchro réussie et l'actualisation lancent deux chargements ; le plus ancien pouvait écraser le plus récent (point noté dans PROJECT.md).
- **Fix:** compteur de génération. Pas de test dédié.
- **Committed in:** `1f8b0bc`

**3. [Rule 2 - Missing Critical] Relecture des abonnements et des lus en erreur**
- **Found during:** Task 1 (note du plan 08-06)
- **Issue:** `subscriptionProvider` et `readIdsProvider` ne réessaient pas seuls ; « Tirez vers le bas pour réessayer » aurait été faux.
- **Fix:** `_refreshAll` les invalide s'ils sont en erreur. La relecture des abonnements est testée, pas celle des lus.
- **Committed in:** `1f8b0bc`

### Autres écarts

- Tâche 2 marquée `tdd="true"` mais écrite après l'écran (tâche 1) : pas de phase RED, sauf pour la correction 1.
- Entre `1f8b0bc` et `6a690bd`, les anciens tests d'accueil ne correspondaient plus à l'écran (ordre prévu par le plan).
- Tests ajoutés au-delà du plan : recherche, scan, activation des notifications, actualisation après erreur.
- Le test des catégories fait défiler jusqu'à la rangée : la vue de 2400 px ne suffit pas à garantir qu'elle soit touchable.

**Total deviations:** 3 auto-fixed (2 bugs, 1 missing critical).

## Issues Encountered

None

## User Setup Required

None.

## Next Phase Readiness

- 08-08 : tests d'intégration dans `MainScreen`. La recherche, le scan et l'activation des notifications sont déjà testés sur `HomeScreen` seul.

## Self-Check: PASSED

`lib/screens/home_screen.dart` et les trois fichiers de tests existent ; commits `1f8b0bc`, `5cfd1a4` et `6a690bd` présents.
