---
phase: 08-nouvel-accueil
plan: 05
subsystem: ui
tags: [flutter, riverpod, onesignal, notifications]

requires:
  - phase: 08-nouvel-accueil
    provides: "TabController d'AlertesScreen et sous-onglet Abonnements (08-02)"
provides:
  - "notificationsProvider (enabled, busy) et toggle(), passerelle injectable notificationGatewayProvider"
  - "Interrupteur « Notifications des rappels » dans Alertes > Abonnements"
  - "FakeNotificationGateway pour les tests"
affects: [08-07, 08-08]

tech-stack:
  added: []
  patterns:
    - "Service à méthodes statiques enveloppé dans une passerelle surchargeable en test"

key-files:
  created:
    - lib/providers/notifications_provider.dart
    - test/helpers/fake_notifications.dart
    - test/notifications_toggle_test.dart
  modified:
    - lib/services/notification_service_mobile.dart
    - lib/services/notification_service_web.dart
    - lib/screens/alertes_screen.dart
    - lib/providers/subscription_provider.dart

key-decisions:
  - "subscriptionProvider sans réessai automatique Riverpod, pour que l'erreur de lecture soit affichée"
  - "HOME-02 reste Pending jusqu'à l'assemblage de l'accueil (08-07)"

patterns-established:
  - "Lire ou changer l'état des notifications : ref.watch(notificationsProvider) et notificationsProvider.notifier.toggle()"

requirements-completed: [HOME-02]

duration: 5min
completed: 2026-12-07
---

# Phase 8 Plan 05: État partagé des notifications Summary

**notificationsProvider Riverpod sur une passerelle OneSignal injectable avec observateur, et interrupteur « Notifications des rappels » toujours visible dans Alertes > Abonnements**

## Performance

- **Duration:** environ 5 min
- **Started:** 2026-12-07T15:50:40Z
- **Completed:** 2026-12-07T15:55:23Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- Un refus ou un échec conserve l'état réel et affiche le message français du contrat.
- L'interrupteur reste visible quand les abonnements chargent ou sont illisibles.
- `'Erreur : $e'` n'est plus affiché ; l'exception va seulement dans `debugPrint`.

## Task Commits

1. **Tâche 1 : passerelle, observateur et provider** - `d0adcde` (test), `367d886` (feat)
2. **Tâche 2 : interrupteur dans Alertes** - `ab04291` (test), `cef0d41` (feat)

## Files Created/Modified

- `lib/providers/notifications_provider.dart` - passerelle, provider et `toggle()`
- `lib/services/notification_service_mobile.dart` - `addOptInObserver` / `removeOptInObserver`
- `lib/services/notification_service_web.dart` - mêmes méthodes, vides
- `lib/screens/alertes_screen.dart` - interrupteur, états données / erreur / chargement
- `lib/providers/subscription_provider.dart` - `retry` désactivé
- `test/helpers/fake_notifications.dart`, `test/notifications_toggle_test.dart` - faux et 13 tests

## Verification

- Tests ciblés du plan (notifications, Alertes, navigation, abonnements, fil, design) : 171 réussis.
- Suite complète `flutter test` : 590 réussis, 4 ignorés, 0 échec.
- `flutter analyze` : No issues found.
- Critères `grep` des deux tâches : conformes.
- Non vérifié sur appareil : permission, désactivation réelle et synchronisation avec les réglages système.

## Decisions Made

Voir `key-decisions`. `requirements-completed` recopie le champ du plan comme l'exige le modèle, mais HOME-02 n'est pas coché dans REQUIREMENTS.md.

## Deviations from Plan

- Le contenu des abonnements est extrait dans `_buildSubscriptions` au lieu d'être écrit en ligne dans le `ListView` ; comportement identique.
- HOME-02 n'a pas été marqué terminé (décision 08-04).

Aucune correction automatique de code n'a été nécessaire.

## Issues Encountered

Trois titres de tests mal échappés lors de l'écriture, corrigés avant le commit RED.

## User Setup Required

None.

## Next Phase Readiness

- `home_screen.dart` garde sa bascule en état local : le partage avec l'accueil sera effectif quand 08-07 le branchera sur `notificationsProvider`.
- Sur web et desktop, l'interrupteur est affiché mais l'activation échoue toujours (notifications non prises en charge) et le message renvoie aux réglages de l'appareil. Le plan ne prévoit pas de le masquer.

---
*Phase: 08-nouvel-accueil*
*Completed: 2026-12-07*

## Self-Check: PASSED

Fichiers créés présents ; commits d0adcde, 367d886, ab04291 et cef0d41 présents.
