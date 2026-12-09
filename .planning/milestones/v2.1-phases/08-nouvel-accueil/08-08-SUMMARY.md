---
phase: 08-nouvel-accueil
plan: 08
subsystem: testing
tags: [flutter, riverpod, widget-test, integration, navigation]

requires:
  - phase: 08-02
    provides: navigationProvider, mise en place de MainScreen en test
  - phase: 08-05
    provides: notificationsProvider, FakeNotificationGateway
  - phase: 08-07
    provides: nouvel accueil assemblé
provides:
  - "Parcours de l'accueil testés dans MainScreen (suivis, recherche, scan, notifications partagées)"
  - "Porte de fin de phase 8 : suite complète verte, analyse sans problème"
affects: [09]

tech-stack:
  added: []
  patterns:
    - "Tests dans MainScreen : mise en place commune dans test/helpers/main_screen_harness.dart"
    - "Vue de test assez haute pour construire tout l'accueil, afin qu'une absence soit significative"

key-files:
  created:
    - test/helpers/main_screen_harness.dart
    - test/home_navigation_test.dart
    - test/home_integration_test.dart
  modified: []

key-decisions:
  - "Mise en place de MainScreen partagée par un helper plutôt que copiée dans les deux fichiers"

requirements-completed: [HOME-01, HOME-03, HOME-04]

duration: 5min
completed: 2026-12-07
---

# Phase 8 Plan 08 : Tests d'intégration et porte de fin de phase Summary

**8 tests dans MainScreen prouvent le câblage de l'accueil : raccourcis vers Alertes, recherche et scan sans changement d'onglet, état des notifications partagé ; suite à 632 réussis et analyse sans problème**

## Performance

- **Duration:** environ 5 min
- **Completed:** 2026-12-07
- **Tasks:** 2
- **Files modified:** 3 (créés)

## Accomplishments

- « Choisir mes marques » ouvre Alertes > Abonnements ; « Voir tout » ouvre Alertes > Fil, même après une visite d'Abonnements.
- La recherche et le scan empilent une page ; l'onglet Accueil reste sélectionné.
- L'interrupteur d'Alertes retire puis réaffiche la carte de l'accueil sans redémarrage.

## Task Commits

1. **Tâche 1 : tests d'intégration MainScreen** - `bc2d497` (test)
2. **Tâche 2 : porte de fin de phase** - aucun changement de code, donc pas de commit propre

## Vérification

- `flutter test` (suite complète) : 632 réussis, 4 ignorés, 0 échec.
- `flutter analyze` : « No issues found! ».
- Les 8 nouveaux tests passent ; aucun `skip:` ni `pumpAndSettle` dans les nouveaux fichiers.
- Contrôle par mutation (annulé ensuite) : sans l'écoute de navigation d'Alertes et avec `ref.read` au lieu de `ref.watch` pour les notifications sur l'accueil, 4 des 8 tests échouent.
- Les critères de succès 2 (dernières alertes) et 4 (compteurs par suivi) de la phase reposent sur les tests des plans précédents, inclus dans la suite complète.

## Decisions Made

Voir `key-decisions`.

## Deviations from Plan

- Tâche 1 marquée `tdd="true"` : le comportement existait déjà, les tests ont passé au premier essai, sans phase RED. Le contrôle par mutation la remplace en partie.
- Fichier ajouté hors liste du plan : `test/helpers/main_screen_harness.dart`.
- Vue de test de 800 x 3000 au lieu de 800 x 1600 avec défilement.
- 8 tests au lieu de 7 : succès et refus de « Activer les notifications » sont séparés.
- Le point de départ cité par le plan (533 réussis) est ancien : la suite était à 624 après 08-07.

Aucun correctif automatique : le code de l'application n'a pas changé.

## Issues Encountered

None

## Correctifs à planifier

- **Correspondance sensible aux accents** (RESEARCH, Open Question 1), hors périmètre de la phase 8, déjà signalé à l'utilisateur : `SubscriptionService.matchesSubscriptions` compare avec `toLowerCase().contains`. Un suivi « Nestle » sans accent écarte donc les rappels « Nestlé » du Fil, du résumé de l'accueil et des notifications. Correctif : normaliser les accents des deux côtés dans cette fonction.

## Vérifications manuelles reportées (appareil)

- Permission et désactivation réelles des notifications.
- Icônes de la barre d'état en thème clair et sombre.
- Fluidité du repli de l'en-tête.
- Comportement du clavier.

## User Setup Required

None.

## Next Phase Readiness

- Les 8 plans de la phase 8 sont terminés ; reste la vérification de phase.
- La phase 9 peut refondre le scanner : le test de scan ne vérifie que l'ouverture de `BarcodeScannerPage`.

## Self-Check: PASSED

Les trois fichiers de tests existent ; commit `bc2d497` présent.
