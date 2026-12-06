---
phase: 05-widget-home-screen
plan: 06
subsystem: widget
tags: [flutter, riverpod, widget, gap-closure]
requires: []
provides:
  - "Rafraîchissement du widget aussi sur synchro ignorée (WR-01)"
  - "Lien widget mémorisé pendant l'onboarding puis rejoué (WR-02)"
  - "Erreurs de lien journalisées via debugPrint (WR-03)"
affects: [lib/providers/sync_provider.dart, lib/widgets/widget_link_host.dart, lib/services/widget_link_handler.dart]
key-files:
  modified:
    - lib/providers/sync_provider.dart
    - lib/widgets/widget_link_host.dart
    - lib/services/widget_link_handler.dart
    - test/widget_refresh_hooks_test.dart
    - test/widget_link_host_test.dart
requirements: [WDGT-02, WDGT-03]
metrics:
  completed: 2026-12-06
  tasks: 2
---

# Phase 5 Plan 06 : fermeture WR-01/02/03 Summary

Le widget est rafraîchi depuis la base locale même quand la synchro est ignorée, et un lien widget reçu pendant l'onboarding est ouvert dès la fin de celui-ci.

## Réalisé

- **Tâche 1 (171e433)** : `_refreshWidget()` (erreurs journalisées) appelé dans la branche throttle et pour tout résultat réussi ; `syncSuccessTickProvider` n'est incrémenté que si `!result.skipped`. Deux tests ajoutés (throttle, skipped du service).
- **Tâche 2 (ece0dc3)** : `_pending` + `didUpdateWidget` dans `WidgetLinkHost` (rejeu après frame quand `enabled` passe à true, dernier lien conservé) ; lecture du `initialLink` même si désactivé ; `catch (_)` remplacés par `debugPrint` dans le host et `openWidgetLink`. Validation stricte T-5-01 inchangée (le lien mémorisé repasse par `openWidgetLink`, T-5-13). Deux tests onboarding ajoutés.

## Deviations from Plan

None - plan exécuté tel qu'écrit.

## Vérification

- Tests ciblés (widget_refresh_hooks, sync_triggers, widget_link_host, widget_link) verts ; `flutter analyze` sans problème sur les fichiers touchés.
- `flutter test` complet : 362 réussis, seul `test/widget_test.dart` (préexistant, hors périmètre) échoue.

## Self-Check: PASSED
