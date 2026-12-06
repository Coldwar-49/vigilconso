# Milestones

## v2.0 Recherche, alertes, offline et widget (Shipped: 2026-12-06)

**Phases completed:** 6 phases, 37 plans

**Key accomplishments:**

- **Recherche & filtres (phase 1)** : recherche globale, autocomplétion, historique, filtres risque / date / marque, tri et statut lu / non-lu.
- **Refactoring (phase 2)** : modèle `Rappel` typé, migration Riverpod, utilitaires image / date extraits, scanner passé sur l'API v2.1, formulaire de contact réel, OneSignal via `--dart-define`, écritures de favoris sérialisées.
- **Alertes personnalisées (phase 3)** : abonnements marques / catégories, fil « Mes alertes », filtrage des notifications push au premier plan.
- **Mode offline (phase 4)** : cache SQLite (drift), synchronisation en arrière-plan, bandeau d'état de synchro, repli local sur tous les écrans.
- **Widget Android (phase 5)** : widget du dernier rappel, ouverture directe de la fiche depuis le widget.
- **Tests & qualité (phase 6)** : 403 tests, `flutter analyze` à 0 issue, couverture mesurée de `RappelService` (87 %) et `FavoritesService` (99 %), rapport de préparation à la release.

**Known gaps / deferred at close** (voir STATE.md « Deferred Items » et `milestones/v2.0-MILESTONE-AUDIT.md`) :

- TECH-01 accepté avec écart : `dynamic` / `Map` subsiste dans la page de détail, l'accueil et les favoris ; typage complet reporté en v2.1.
- ALRT-03, WDGT-01 à WDGT-03 : code livré, validation sur appareil en attente.
- 10 éléments ouverts : 4 UAT partielles (phases 1, 3, 5, 6) et 6 vérifications `human_needed`.
- Release : identifiant `com.example.vigilconso`, signature en clé debug, licences SDK, pas de CI.

---
