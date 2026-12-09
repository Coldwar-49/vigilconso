---
phase: 10-finitions-et-accessibilit
plan: 02
subsystem: ui
tags: [flutter, etats, hors-ligne, scanner]

requires:
  - phase: 09-refonte-des-crans
    provides: StateMessage, OfflineEmptyState, RappelCardShimmer
provides:
  - StateMessage.actionLoading et OfflineEmptyState.scrollable
  - ScannerCameraError (lib/screens/barcode_scanner.dart)
  - états de chargement, vide et erreur communs à l'accueil, aux listes et au scanner
affects: [10-03, 10-04, 10-05]

tech-stack:
  added: []
  patterns: [textes d'erreur fixes, exception seulement dans debugPrint]

key-files:
  created:
    - test/states_consistency_test.dart
  modified:
    - lib/screens/home_screen.dart
    - lib/screens/follow_rappels_screen.dart
    - lib/screens/search_screen.dart
    - lib/screens/alertes_screen.dart
    - lib/screens/barcode_scanner.dart
    - lib/widgets/state_message.dart
    - lib/widgets/offline_empty_state.dart
    - lib/widgets/first_launch_offline_view.dart
    - lib/widgets/shimmer_loading.dart
    - lib/widgets/home/follow_summary_section.dart

key-decisions:
  - "POLISH-01 reste Pending jusqu'à la porte de fin de phase (10-05)"
  - "La consigne de visée est masquée quand la caméra ne démarre pas"

patterns-established:
  - "Erreur réseau : wifi_off_rounded, « Vérifiez votre connexion, puis réessayez. », « Réessayer »"

requirements-completed: []

duration: 15min
completed: 2026-12-08
---

# Phase 10 Plan 02 : états homogènes

**Chargement, vide, erreur et hors ligne reposent sur les composants partagés, de l'accueil au scanner.**

## Performance

- **Durée :** environ 15 min
- **Terminé :** 2026-12-08
- **Tâches :** 3
- **Fichiers :** 10 sous `lib/`, 6 sous `test/`

## Réalisations

- Accueil : erreur avec « Réessayer », état vide commun, et hors ligne sans donnée `OfflineEmptyState` (jamais « Aucune alerte disponible »).
- Squelettes en double supprimés ; le résumé des suivis est animé comme les autres ; la vue de premier lancement défile à 200 %.
- Suivi, recherche et abonnements : mêmes titres sans point, même texte réseau.
- Le défaut de l'historique qui masquait une recherche par filtres seuls a été reproduit par le test, puis corrigé.
- Scanner : « Caméra non autorisée », « Scan impossible » et « Caméra indisponible » s'affichent comme des erreurs.

## Commits

1. **Tâche 1 : composants d'état et accueil** : `dd7380b`
2. **Tâche 2 : listes** : `e1ef9c8`
3. **Tâche 3 : scanner** : `8b0c6f3`

Les tests ont été vus en échec avant le code. Les phases RED et GREEN partagent un commit (consigne : un commit par tâche).

## Vérification

- `flutter test` : code de sortie 0, 842 réussis, 4 ignorés.
- `flutter analyze` : aucun problème.
- Rien n'a été essayé sur un appareil ou un émulateur.

## Écarts par rapport au plan

- **[Règle 1] Consigne de visée** : « Placez le code-barres devant la caméra » restait affichée par-dessus l'erreur de caméra ; elle est masquée dans ce cas (`lib/screens/barcode_scanner.dart`, `8b0c6f3`).
- **[Règle 3] Geste d'actualisation des tests** : l'accueil étant plus haut, le centre de l'écran tombe sur « Toutes les catégories », d'où le `fling` synthétique n'actualise pas. Un glissement progressif depuis ce même point actualise bien. Le geste du test part désormais du titre « Dernières alertes » (`test/home_screen_states_test.dart`, `dd7380b`).
- Tests existants mis à jour avec les nouveaux textes : `home_screen_states`, `follow_rappels_screen`, `alertes_favoris_design`, `notifications_toggle`, `search_screen_design`.

## À regarder sur appareil

- Sur le scanner en erreur, la grande icône de code-barres reste au-dessus de l'icône d'erreur (le plan ne demandait pas de la retirer).
- Tirer pour actualiser sur l'accueil, y compris en partant d'un bouton.

## Étape suivante

Prêt pour 10-03.

## Self-Check: PASSED

Le fichier créé existe et les 3 commits sont dans l'historique.
