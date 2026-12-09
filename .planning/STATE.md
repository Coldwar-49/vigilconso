---
gsd_state_version: 1.0
milestone: v2.1
milestone_name: Design
status: Awaiting next milestone
stopped_at: Completed 10-05-PLAN.md
last_updated: "2026-12-09T15:09:17.293Z"
last_activity: 2026-12-09 — Milestone v2.1 completed and archived
progress:
  total_phases: 5
  completed_phases: 5
  total_plans: 33
  completed_plans: 33
  percent: 100
---

# Project State: VigilConso v2.1

## Project Reference

See: `.planning/PROJECT.md` (updated 2026-12-06)

**Core value:** Permettre à tout consommateur français d'être alerté rapidement quand un produit qu'il utilise fait l'objet d'un rappel.
**Current focus:** Milestone complete

## Current Position

Phase: Milestone v2.1 complete
Plan: —
Status: Awaiting next milestone
Last activity: 2026-12-09 — Milestone v2.1 completed and archived

## Workflow

- **Mode:** YOLO (auto-approve)
- **Granularity:** Standard
- **Parallelization:** Yes
- **Research per phase:** Yes
- **Plan check:** Yes
- **Verifier:** Yes

## Contrainte transverse

Les 403 tests et `flutter analyze` à 0 issue restent verts à la fin de chaque phase.

## Phase History (v2.1)

| Phase | Status | Completed |
|-------|--------|-----------|
| 7 — Système de design | ⬜ Pending | — |
| 8 — Nouvel accueil | ⬜ Pending | — |
| 9 — Refonte des écrans | ⬜ Pending | — |
| 10 — Finitions et accessibilité | ⬜ Pending | — |

## Accumulated Context

### Decisions

- v2.0 livrée (phases 1-6) ; v2.1 continue la numérotation à la phase 7.
- v2.1 ne change que le design et la présentation : pas de nouvelle fonctionnalité métier.
- [Phase 08]: 08-01 : compte de non-lus par suivi nullable (jamais 0 si inconnu), limite a 100 resultats par suivi
- [Phase 08]: 08-02 : navigation entre onglets par navigationProvider (bascule d'onglet, aucune page empilée)
- [Phase 08]: 08-03 : le délégué d'en-tête transmet la saisie brute ; trim et navigation restent à l'appelant (08-07)
- [Phase 08]: 08-04 : blocs d'accueil sans provider ; HOME-02 reste Pending jusqu'à l'assemblage (08-07)
- [Phase 08]: 08-05 : état des notifications partagé par notificationsProvider ; subscriptionProvider sans réessai automatique
- [Phase 08]: 08-06 : le tirer-pour-actualiser de l'accueil (08-07) doit invalider followRappelsProvider et subscriptionProvider ; HOME-04 Pending jusqu'à l'assemblage
- [Phase 08]: 08-07 : accueil assemblé ; l'actualisation relance suivis, abonnements et lus en erreur ; la section des suivis reste montée au défilement
- [Phase 08]: 08-08 : parcours de l'accueil testés dans MainScreen ; correctif des accents dans matchesSubscriptions à planifier
- [Phase 09]: 09-01 : StateMessage, ContentWidth et bouton destructif disponibles ; SCRN-01 et SCRN-03 Pending jusqu'aux écrans
- [Phase 09]: 09-02 : RappelCardLayout commun ; RappelCard sans marge (écart ajouté par les listes dans 09-04 à 09-07)
- [Phase 09]: 09-03 : une erreur de « Rafraîchir » est journalisée et le bouton libéré ; SCRN-01 Pending jusqu'aux écrans
- [Phase 09]: 09-04 : liste, filtres et catégories restylés ; SCRN-01 Pending jusqu'à 09-05 et 09-08
- [Phase 09]: 09-05 : recherche restylée ; SCRN-01 Pending jusqu'à 09-08
- [Phase 09]: 09-06 : fiche détail restylée ; ligne « Conditionnement » retirée (clé absente de l'API)
- [Phase 09]: 09-07 : Fil, suivi, abonnements et favoris restylés ; OfflineEmptyState défile sur toute la surface ; favoritesProvider sans réessai automatique
- [Phase 09]: 09-08 : scanner, À propos, Contact et onboarding restylés ; porte de phase verte (764 tests) ; constats antérieurs dans deferred-items.md de la phase 9
- [Phase 09.1]: 09.1-01 : risques et consignes séparés sur « | » seulement ; badge de danger neutre, niveaux et filtre supprimés ; RiskColors réservé au scan
- [Phase 09.1]: 09.1-02 : lots, codes-barres et dates tirés de identification_produits (valeur brute si non reconnue) ; liens http/https ouverts sans canLaunchUrl, message si échec ; à contrôler sur Android 11+
- [Phase 09.1]: 09.1-03 : « Actualiser » dans la barre de la liste par catégorie ; une recherche sans résultat ne déclare plus la catégorie vide
- [Phase 10]: 10-01 : catégories et dates mises en forme par display_labels.dart ; POLISH-02 reste Pending jusqu'à 10-05
- [Phase 10]: 10-02 : états communs (StateMessage, OfflineEmptyState, RappelCardShimmer) ; POLISH-01 reste Pending jusqu'à 10-05
- [Phase 10]: 10-03 : libellé unique des cartes (danger compris), erreurs et résultats annoncés ; POLISH-03 reste Pending jusqu'à 10-05
- [Phase 10]: 10-04 : matrice des écrans à 100 % et 200 % (accessibility_screens_test.dart) ; ProductSearchBar partagée ; POLISH-03 reste Pending jusqu'à 10-05
- [Phase 10]: 10-05 : mouvements coupés par reduceMotionOf, fondu StateFade par type d'état, mises en page aérées à partir de 150 % ; POLISH-01 à 04 complètes, contrôles sur appareil à faire

### Blockers/Concerns

- Aucun pour le design. Dette v2.0 hors périmètre (TECH-01, QUAL-01/02, STORE-01, DEVC-01, IOS-01) : voir Future Requirements.

## Deferred Items

Items acknowledged and deferred at milestone close on 2026-12-06:

| Category | Item | Status |
|----------|------|--------|
| uat_gap | 01-HUMAN-UAT.md | partial |
| uat_gap | 03-UAT.md | partial |
| uat_gap | 05-UAT.md | partial |
| uat_gap | 06-HUMAN-UAT.md | partial |
| verification_gap | 01-VERIFICATION.md à 06-VERIFICATION.md | human_needed |
| accepted_deviation | TECH-01 (typage complet des écrans, reporté) | override dans 02-VERIFICATION.md |

Items acknowledged and deferred at milestone close on 2026-12-09 (v2.1, clôture avant essais sur appareil, choix de l'utilisateur) :

| Category | Item | Status |
|----------|------|--------|
| uat_gap | 08-HUMAN-UAT.md (6 scénarios) | partial |
| uat_gap | 09-HUMAN-UAT.md (6 scénarios) | partial |
| uat_gap | 09.1-HUMAN-UAT.md (3 scénarios) | partial |
| uat_gap | 10-HUMAN-UAT.md (7 scénarios) | partial |
| verification_gap | 08, 09, 09.1, 10 -VERIFICATION.md | human_needed |

## Session Continuity

Last session: 2026-12-08T18:32:00.907Z
Stopped at: Completed 10-05-PLAN.md
Next: jalon v2.1 clôturé le 2026-12-09 ; essais sur appareil à faire (voir Deferred Items), puis /gsd-new-milestone

## Operator Next Steps

- Start the next milestone with /gsd-new-milestone
