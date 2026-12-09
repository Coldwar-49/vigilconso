---
phase: 09-refonte-des-crans
plan: 07
subsystem: ui
tags: [flutter, riverpod, design-system, favoris, abonnements]

requires:
  - phase: 09-refonte-des-crans
    provides: StateMessage, ContentWidth, bouton destructif (09-01), RappelCard partagée (09-02)
provides:
  - Fil, liste d'un suivi, abonnements et favoris au nouveau design (SCRN-03)
  - Tirer-pour-actualiser sur toute la surface d'une liste vide (D-07-1)
affects: [09-08]

tech-stack:
  added: []
  patterns:
    - "États vides et erreurs : StateMessage donné directement à PullToRefresh"
    - "Provider de lecture locale sans réessai automatique, pour que l'erreur soit visible"
    - "Test widget : amorcer SharedPreferences, ne pas passer par SubscriptionService (OneSignal ne répond pas)"

key-files:
  created:
    - test/alertes_favoris_design_test.dart
  modified:
    - lib/screens/follow_rappels_screen.dart
    - lib/screens/mes_alertes_screen.dart
    - lib/screens/alertes_screen.dart
    - lib/screens/favorites_screen.dart
    - lib/widgets/offline_empty_state.dart
    - lib/providers/favorites_provider.dart
    - test/follow_rappels_screen_test.dart

key-decisions:
  - "OfflineEmptyState s'appuie sur StateMessage : le geste répond partout, aussi dans la liste de catégorie et la recherche"
  - "favoritesProvider sans réessai automatique, comme subscriptionProvider"
  - "« Réessayer » du Fil relit aussi les abonnements s'ils sont en erreur"

requirements-completed: [SCRN-03]

duration: 37min
completed: 2026-12-08
---

# Phase 9 Plan 07: Alertes, abonnements et favoris Summary

**Fil, suivi, abonnements et favoris au nouveau design, avec cartes partagées, erreurs à texte fixe et actualisation possible sur toute liste vide**

## Performance

- **Duration:** environ 37 min
- **Started:** 2026-12-08T14:32:31Z
- **Completed:** 2026-12-08T15:09:00Z
- **Tasks:** 3
- **Files modified:** 8

## Task Commits

1. **Tâche 1 : liste d'un suivi et Fil** - `7cd6c75` (test), `1ca4b92` (feat)
2. **Tâche 2 : abonnements** - `f5f2c03` (test), `99ec46c` (feat)
3. **Tâche 3 : favoris** - `ba7f27d` (test), `2e0bc90` (feat)

## Vérification

- `flutter test` : 743 réussis, 4 ignorés, 0 échec
- `flutter analyze` : No issues found
- Critères grep des trois tâches : conformes
- Échecs RED constatés avant chaque implémentation
- Pas de contrôle visuel sur appareil ou émulateur

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Geste inopérant hors du texte hors ligne**
- **Found during:** Tâche 1
- **Issue:** donné directement à PullToRefresh, OfflineEmptyState ne défilait que sur la hauteur de son contenu
- **Fix:** OfflineEmptyState s'appuie sur StateMessage (même apparence, toute la surface défile)
- **Files modified:** lib/widgets/offline_empty_state.dart
- **Commit:** 1ca4b92

**2. [Rule 1 - Bug] « Réessayer » du Fil sans effet sur une erreur d'abonnements**
- **Found during:** Tâche 1
- **Issue:** invalider alertesRappelsProvider seul gardait l'erreur de subscriptionProvider
- **Fix:** le réessai invalide aussi subscriptionProvider quand il est en erreur
- **Files modified:** lib/screens/mes_alertes_screen.dart
- **Commit:** 1ca4b92

**3. [Rule 1 - Bug] Erreur de lecture des favoris masquée**
- **Found during:** Tâche 3
- **Issue:** le réessai automatique de Riverpod laissait le squelette à la place de l'erreur
- **Fix:** `retry: (_, __) => null` sur favoritesProvider
- **Files modified:** lib/providers/favorites_provider.dart
- **Commit:** 2e0bc90

## Issues Encountered

- Les nouveaux tests des abonnements chargent la police Inter : avec la police de test, l'action « Ajouter une marque » passe à la ligne à 360 dp.

## Points à surveiller

- `alertesRappelsProvider` garde le réessai automatique de Riverpod (non modifié). Sur une erreur réseau persistante sans repli local, l'erreur du Fil peut n'apparaître qu'après plusieurs essais. Non vérifié dans l'application.

## Next Phase Readiness

Prêt pour 09-08.

## Self-Check: PASSED

Fichiers créés et modifiés présents, six commits de tâche présents dans l'historique.
