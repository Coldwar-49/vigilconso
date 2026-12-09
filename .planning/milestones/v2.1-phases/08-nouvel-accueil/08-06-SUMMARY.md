---
phase: 08-nouvel-accueil
plan: 06
subsystem: ui
tags: [flutter, riverpod, accessibility, offline]

requires:
  - phase: 08-01
    provides: followRappelsProvider, followSummaryProvider, readIdsProvider
  - phase: 08-02
    provides: navigationProvider.openAlertes
  - phase: 08-04
    provides: categoryIconFor
provides:
  - FollowSummarySection, formatUnreadCount, unreadSemantics
  - FollowRappelsScreen(follow:, title:)
affects: [08-07, 08-08]

tech-stack:
  added: []
  patterns:
    - "Compteur et liste d'un suivi lisent le même followRappelsProvider(follow)"

key-files:
  created:
    - lib/screens/follow_rappels_screen.dart
    - lib/widgets/home/follow_summary_section.dart
    - test/follow_rappels_screen_test.dart
    - test/home_follow_summary_test.dart
  modified: []

key-decisions:
  - "HOME-04 reste Pending jusqu'à la pose de la section sur l'accueil (08-07)"

requirements-completed: []  # HOME-04 : section livrée, pas encore posée sur l'accueil

completed: 2026-12-07
---

# Phase 8 Plan 06 : Résumé « Mes alertes suivies » et liste d'un suivi Summary

**Section d'accueil à 3 suivis triés avec compteurs de non-lus (« — » si inconnu, « 99+ » au-delà de 99) et page de liste d'un seul suivi sur le même provider**

## Accomplishments
- Invitation « Suivez vos marques » sans suivi ; jamais pendant la lecture des abonnements ni après son échec.
- Hors ligne : mention des 30 jours sous la carte ; liste locale vide rendue par `OfflineEmptyState`.
- Compteur égal au nombre de cartes « NON LU » de la liste, et mis à jour après lecture d'une fiche (test de bout en bout).

## Task Commits

1. **Tâche 1 : FollowRappelsScreen** - `fd7c9a9` (test), `b9132f5` (feat)
2. **Tâche 2 : FollowSummarySection** - `4d4f6f4` (test), `93021f6` (feat)

## Vérification

- `flutter test` (suite complète) : 609 réussis, 4 ignorés, 0 échec.
- `flutter analyze` : No issues found.
- Critères `grep` des deux tâches : conformes.
- RED constaté avant chaque implémentation (fichiers absents à la compilation).

## Deviations from Plan

- Test 6 de la tâche 1 : attente de la transition de retour portée à 1 s (400 ms ne suffisaient pas à retirer la fiche). Le commit `feat` contient cette correction du test.
- Test 6 de la tâche 1 : `MockClient` non utilisé, la fiche de test ne déclenche aucune requête.
- `requirements.mark-complete HOME-04` non exécuté : la section n'est pas encore visible sur l'accueil.

## Limites connues

- L'API limite un suivi à 100 résultats. « 99+ » couvre le cas de 100 non-lus ; si une partie des 100 est lue (ou écartée par le filtre local), le nombre affiché ne compte pas les rappels plus anciens non récupérés. La liste a la même limite.

## Pour le plan 08-07

- Poser `const FollowSummarySection()` dans l'accueil (la section n'ajoute aucune marge horizontale).
- Le tirer-pour-actualiser de l'accueil doit invalider `followRappelsProvider` et, après un échec de lecture, `subscriptionProvider` : `syncSuccessTickProvider` ne change pas si la synchro échoue, et ces providers ne réessaient pas seuls. Sans cela, le message « Tirez vers le bas pour réessayer » serait faux.

## User Setup Required

Aucun.

## Self-Check: PASSED
