---
phase: 08-nouvel-accueil
plan: 02
subsystem: ui
tags: [flutter, riverpod, navigation, tabcontroller]

requires: []
provides:
  - "navigationProvider : onglet courant et demande de sous-onglet Alertes"
  - "openAlertes(AlertesSubTab.fil | abonnements) utilisable depuis n'importe quel écran"
affects: [08-06, 08-07, 08-08]

tech-stack:
  added: []
  patterns:
    - "Navigation entre onglets par un Notifier Riverpod avec numéro de séquence"

key-files:
  created:
    - lib/providers/navigation_provider.dart
    - test/main_navigation_test.dart
  modified:
    - lib/screens/main_screen.dart
    - lib/screens/alertes_screen.dart

key-decisions:
  - "MainScreen reste un ConsumerStatefulWidget ; seul l'index local est remplacé par navigationProvider"
  - "HOME-04 reste Pending : ce plan ne livre que la navigation, le résumé visible arrive avec 08-06 et 08-07"

patterns-established:
  - "Changer d'onglet : ref.read(navigationProvider.notifier).selectTab(i) ou openAlertes(sousOnglet)"

requirements-completed: [HOME-04]

duration: 5min
completed: 2026-12-07
---

# Phase 8 Plan 02: Navigation partagée Summary

**navigationProvider Riverpod qui pilote l'IndexedStack de MainScreen et un TabController propre à AlertesScreen, pour ouvrir Alertes > Fil ou Abonnements sans page empilée**

## Performance

- **Duration:** environ 5 min
- **Started:** 2026-12-07T15:30:51Z
- **Completed:** 2026-12-07T15:35:02Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments

- `openAlertes(...)` bascule sur l'onglet Alertes et le bon sous-onglet.
- Le badge Accueil est remis à zéro à chaque arrivée sur l'onglet, par la barre ou par le provider.
- Le gate du premier lancement hors ligne est inchangé (T-08-05) et le TabController est libéré (T-08-06).

## Task Commits

1. **Tâche 1 : navigationProvider et MainScreen** - `adae714` (test), `895573d` (feat)
2. **Tâche 2 : TabController d'AlertesScreen** - `eca81a8` (test), `7b38ead` (feat)

## Files Created/Modified

- `lib/providers/navigation_provider.dart` - `navigationProvider`, `AlertesSubTab`, `NavigationRequest`, index d'onglets
- `lib/screens/main_screen.dart` - index et badge pilotés par le provider
- `lib/screens/alertes_screen.dart` - TabController explicite à la place de `DefaultTabController`
- `test/main_navigation_test.dart` - 1 test unitaire et 3 tests de widget

## Verification

- Tests ciblés du plan (4 fichiers) : 36 réussis.
- Suite complète `flutter test` : 550 réussis, 4 ignorés, 0 échec.
- `flutter analyze` : No issues found.
- Critères `grep` des deux tâches : conformes.

## TDD Gate Compliance

Chaque tâche a un commit `test` en échec suivi d'un commit `feat`. À la tâche 2, le test du badge passait déjà au RED, car ce comportement vient de la tâche 1 ; les deux tests de sous-onglet échouaient.

## Decisions Made

Voir `key-decisions`. `requirements-completed` recopie le champ du plan comme l'exige le modèle, mais HOME-04 n'est pas coché dans REQUIREMENTS.md.

## Deviations from Plan

- Le test unitaire du provider a été écrit dès la tâche 1 (cycle TDD), alors que le plan rattache le fichier de test à la tâche 2.
- HOME-04 n'a pas été marqué terminé : les plans 08-06 à 08-08 le portent aussi.

Aucune correction automatique de code n'a été nécessaire.

## Issues Encountered

None.

## User Setup Required

None.

## Next Phase Readiness

La navigation est prête pour « Voir tout » et « Choisir mes marques » (plan 08-06).

---
*Phase: 08-nouvel-accueil*
*Completed: 2026-12-07*

## Self-Check: PASSED

Fichiers créés présents ; commits adae714, 895573d, eca81a8 et 7b38ead présents.
