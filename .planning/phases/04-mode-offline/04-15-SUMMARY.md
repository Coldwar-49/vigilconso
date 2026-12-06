---
phase: 04-mode-offline
plan: 15
subsystem: favorites-enrichment
tags: [offline, favorites, riverpod, sync]
requires: [04-03, 04-09, 04-14]
provides:
  - FavoritesService.mergeEnriched (fusion verrouillée sans perte)
  - FavoritesEnrichment.isLossy / run -> EnrichmentOutcome
  - syncSuccessTickProvider (signal de vraie sync réussie de la session)
key-files:
  created: [lib/services/favorites_enrichment.dart, test/favorites_enrichment_test.dart]
  modified: [lib/services/favorites_service.dart, lib/providers/favorites_provider.dart, lib/providers/sync_provider.dart, test/sync_triggers_test.dart]
requirements: [OFFL-01]
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 15: Enrichissement des favoris anciens Summary

Les favoris enregistrés par d'anciennes versions (JSON incomplet) sont complétés par id (base locale puis API) après la première vraie sync réussie de la session, sans jamais supprimer, réordonner ni blanchir un favori.

## Réalisé
- `mergeEnriched` : sous `_lock`, relit la liste, remplace uniquement les entrées de même clé au même rang, ignore les valeurs fraîches nulles/vides, conserve les clés absentes de la fraîche, abandonne sans écriture si la longueur change.
- `FavoritesEnrichment.run` : lots de 50 ids entiers (`id in (...)` encodé), 30 s de timeout, ids de réponse vérifiés ; `complete=false` si un lot échoue ; ne lève jamais ; aucun appel remove/clear.
- `syncSuccessTickProvider` incrémenté uniquement par un `SyncController.sync()` réussi et non ignoré.
- `FavoritesNotifier.build` écoute le tick (pas de `fireImmediately`), drapeau de session posé seulement après un run complet, garde anti-doublon en vol ; état hors du notifier pour survivre à `invalidateSelf`.
- Vérification en direct : l'API ODSQL accepte `where=id in (14663,14698)` (2 résultats), donc pas de repli `id=.. or id=..`.

## Commits
- 9c267ae : tâche 1 (service, enrichissement, tests)
- 9c09a22 : tâche 2 (tick, déclencheur, tests)

## Deviations from Plan
None - plan exécuté tel qu'écrit (le test provider-level lit `syncControllerProvider` pour initialiser le FakeSyncController).

## Verification
`flutter test` complet : seul l'échec connu `widget_test.dart`. `flutter analyze lib/services lib/providers` : aucun problème.

## Self-Check: PASSED
