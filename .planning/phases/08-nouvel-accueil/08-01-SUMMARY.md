---
phase: 08-nouvel-accueil
plan: 01
subsystem: state
tags: [flutter, riverpod, shared_preferences, drift, offline]

requires:
  - phase: v2.0
    provides: fetchSubscribedRappels, ReadStatusService, subscriptionProvider, LocalRappelStore
provides:
  - ReadStatusService.revision et readIdsProvider (statut de lecture observable)
  - followRappelsProvider (une requête par suivi), followSummaryProvider, sortFollowLines, countUnread
  - Fil « Mes alertes » branché sur readIdsProvider
  - helper de test subscriptionPrefs
affects: [08-02, 08-06, 08-07, 08-08]

tech-stack:
  added: []
  patterns:
    - "ValueNotifier dans un service + provider qui s'invalide (addListener / invalidateSelf)"
    - "FutureProvider.autoDispose.family à clé record, sans réessai"

key-files:
  created:
    - lib/providers/read_status_provider.dart
    - lib/providers/follow_summary_provider.dart
    - test/read_status_provider_test.dart
    - test/follow_summary_provider_test.dart
    - test/helpers/subscription_seed.dart
  modified:
    - lib/services/read_status_service.dart
    - lib/screens/mes_alertes_screen.dart

key-decisions:
  - "Un compte inconnu vaut null (jamais 0) ; loading et error sont des états distincts de la ligne"
  - "Le filtre du Fil (sensible aux accents) est réutilisé tel quel"
  - "HOME-04 non coché : ce plan ne livre que les données, l'affichage vient dans les plans suivants"

patterns-established:
  - "Les suivis gardent leur source (fromLocal) pour eux : filFromLocalProvider reste au Fil"

requirements-completed: []  # HOME-04 partiel : données seulement (voir Deviations)

duration: 5min
completed: 2026-12-07
---

# Phase 8 Plan 01 : Données du résumé « Mes alertes suivies » Summary

**Statut de lecture observable et compteur de non-lus par marque ou catégorie suivie, avec une requête API par suivi et un résumé trié**

## Performance

- **Duration:** environ 5 min
- **Completed:** 2026-12-07
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments
- Le Fil observe les lus : un rappel lu ailleurs est mis à jour sans redémarrer.
- Chaque suivi est interrogé séparément : une grosse catégorie n'évince plus une marque.
- Erreur et chargement ne produisent jamais 0 ; les suivis ne pilotent pas le bandeau hors ligne du Fil.

## Task Commits

1. **Tâche 1 : statut de lecture observable** - `95b8736` (test), `5fa5263` (feat)
2. **Tâche 2 : provider par suivi et résumé** - `91a321b` (test), `669b3cd` (feat)

## Vérification

- `flutter test` (suite complète) : 546 réussis, 4 ignorés, 0 échec.
- `flutter analyze` : No issues found.
- Critères `grep` des deux tâches : conformes.
- RED constaté avant chaque implémentation (symboles absents à la compilation).

## Deviations from Plan

Code : plan exécuté comme écrit.

Suivi : `requirements.mark-complete HOME-04` n'est pas exécuté. L'exigence demande un résumé visible sur l'accueil, et les plans 08-02, 08-06, 08-07 et 08-08 la portent aussi.

## Limites connues (pour les plans suivants)

- `fetchSubscribedRappels` est limité à 100 résultats : le compte d'un suivi plafonne à 100. L'affichage ne doit pas le présenter comme exact à ce seuil.
- L'identifiant de lecture est en pratique le libellé : deux rappels de même libellé partagent le statut lu. Comportement antérieur, clé non modifiée.
- Une fiche ouverte depuis une carte brute sans libellé peut enregistrer un autre id que `Rappel.toJson()` (piège 1 de la recherche).

## Issues Encountered

Aucun.

## User Setup Required

Aucun.

## Next Phase Readiness

`followSummaryProvider` est prêt à être consommé par l'interface (non branché à ce stade, comme prévu).

## Self-Check: PASSED
