# Project Retrospective

*A living document updated after each milestone. Lessons feed forward into future planning.*

## Milestone: v2.0 — Recherche, alertes, offline et widget

**Shipped:** 2026-12-06
**Phases:** 6 | **Plans:** 37

### What Was Built
- Recherche globale, filtres, historique, tri et statut lu / non-lu (phase 1).
- Refactoring Riverpod, modèle `Rappel`, scanner API v2.1, contact réel (phase 2).
- Alertes marques / catégories et fil « Mes alertes » (phase 3).
- Mode offline : cache SQLite (drift), synchro en arrière-plan (phase 4).
- Widget Android (phase 5) et suite de tests (403) avec `flutter analyze` à 0 issue (phase 6).

### What Worked
- Les vérifications indépendantes ont attrapé des écarts réels que les SUMMARY ne montraient pas (bug du e-mail « gamil », gaps de la phase 3 restés ouverts dans un rapport périmé).
- Les plans de gap-closure ont refermé les 4 gaps de la phase 3 sans reprise de phase.
- Les tests mesurés (couverture, suite complète) ont servi de preuve plutôt que les affirmations des agents.

### What Was Inefficient
- Les phases 2 et 4 ont été closes sans `VERIFICATION.md` : l'audit de jalon a dû les produire a posteriori.
- `REQUIREMENTS.md` et le tableau de traçabilité n'ont pas été tenus à jour phase par phase : une trentaine de cases à rattraper à la fin.
- Les commandes `state.advance-plan` / `state.update-progress` échouaient sur le format de `STATE.md` pendant la phase 6 ; le suivi de position a été dégradé.
- Un reviewer a renvoyé son rapport au lieu d'écrire `REVIEW.md` : il a fallu le rédiger à la main.
- La phase 4 a 16 plans, dont la plupart de rattrapage : le périmètre initial était sous-estimé.

### Patterns Established
- Un test de non-régression accompagne chaque correctif de bug (ex. adresse e-mail de contact).
- Les écarts acceptés sont consignés par un `overrides:` dans le `VERIFICATION.md` concerné, avec date et report de version.
- Les éléments qui exigent un appareil réel vont en `human_needed`, jamais en échec ni en succès implicite.

### Key Lessons
1. Faire produire le `VERIFICATION.md` à la fin de chaque phase, pas à l'audit de jalon.
2. Cocher `REQUIREMENTS.md` au moment de la clôture de phase.
3. Ne jamais faire confiance à un rapport d'agent sans relancer `flutter analyze` et `flutter test`.
4. Prévoir une passe appareil réel (push, widget, hors ligne) avant le jalon : l'analyse statique ne la remplace pas.

### Cost Observations
- Model mix : non mesuré
- Sessions : non mesuré
- Notable : l'exécution séquentielle sur l'arbre principal (sans worktree) évite les conflits `flutter test` sous Windows.

---

## Milestone: v2.1 — Design

**Shipped:** 2026-12-09
**Phases:** 5 (dont 09.1 insérée) | **Plans:** 33

### What Was Built
Système de design clair/sombre, nouvel accueil, refonte de tous les écrans, correctifs bloquants (liens officiels, lots, dates, danger réel), finitions et accessibilité.

### What Worked
- Garde-fous de tests de matrice d'écrans (360x640, 100 % et 200 %) qui rattrapent les débordements.
- Phase décimale 09.1 pour traiter les défauts bloquants avant les finitions.

### What Was Inefficient
- Les défauts de données (lots, danger, liens) n'ont été vus qu'après la refonte des écrans.
- Essais sur appareil jamais faits avant la clôture : 22 scénarios en attente.

### Patterns Established
- Composants partagés (StateMessage, RappelCardLayout, ProductSearchBar) et `reduceMotionOf` pour les mouvements.

### Key Lessons
1. Vérifier les données affichées sur un appareil réel avant de polir le design.
2. Le scan n'ouvre pas la fiche : à traiter en priorité au prochain jalon.

### Cost Observations
- Model mix : non mesuré
- Sessions : non mesuré

---

## Cross-Milestone Trends

### Process Evolution

| Milestone | Sessions | Phases | Key Change |
|-----------|----------|--------|------------|
| v2.0 | n/m | 6 | Audit de jalon avec vérifications rétroactives et overrides |
| v2.1 | n/m | 5 | Phase décimale 09.1 pour correctifs bloquants ; clôture avant essais appareil |

### Cumulative Quality

| Milestone | Tests | Coverage | Zero-Dep Additions |
|-----------|-------|----------|-------------------|
| v2.0 | 403 | `RappelService` 87 %, `FavoritesService` 99 % (lignes) | n/m |
| v2.1 | 936 | non mesuré | n/m |

### Top Lessons (Verified Across Milestones)

1. (À confirmer sur un deuxième jalon.)
