# Roadmap: VigilConso

## Milestones

- ✅ **v2.0 Recherche, alertes, offline et widget** — Phases 1-6 (shipped 2026-12-06)
- 🚧 **v2.1 Design** — Phases 7-10 (en cours)

## Phases

<details>
<summary>✅ v2.0 Recherche, alertes, offline et widget (Phases 1-6) — SHIPPED 2026-12-06</summary>

- [x] Phase 1: Recherche & Filtres (4/4 plans)
- [x] Phase 2: Refactoring & Qualité Technique (4/4 plans)
- [x] Phase 3: Alertes Personnalisées (4/4 plans)
- [x] Phase 4: Mode Offline (16/16 plans)
- [x] Phase 5: Widget Home Screen Android (6/6 plans)
- [x] Phase 6: Tests & Qualité Finale (3/3 plans)

Détails : `.planning/milestones/v2.0-ROADMAP.md` · Exigences : `.planning/milestones/v2.0-REQUIREMENTS.md` · Audit : `.planning/milestones/v2.0-MILESTONE-AUDIT.md`

</details>

### 🚧 v2.1 Design (En cours)

**Contrainte transverse :** les 403 tests existants et `flutter analyze` à 0 issue restent verts à la fin de chaque phase.

- [x] **Phase 7: Système de design** - Thème clair et sombre, échelle typographique, espacements et composants partagés
- [x] **Phase 8: Nouvel accueil** - Recherche en avant, dernières alertes, scan et résumé de « Mes alertes suivies » (completed 2026-12-07)
- [x] **Phase 9: Refonte des écrans** - Listes, détail, alertes et favoris, scanner, À propos, contact et onboarding (completed 2026-12-08)
- [x] **Phase 09.1: Correctifs bloquants avant finitions** - Liens officiels, lots et dates, danger réel, pagination et messages exacts (completed 2026-12-08)
- [x] **Phase 10: Finitions et accessibilité** - États homogènes, libellés, accessibilité AA et animations sobres (completed 2026-12-08)

## Phase Details

### Phase 7: Système de design

**Goal**: L'app dispose d'une identité visuelle claire et rassurante, en clair et en sombre, portée par des composants partagés prêts à être utilisés par tous les écrans
**Depends on**: Nothing (première phase du jalon v2.1)
**Requirements**: DSGN-01, DSGN-02, DSGN-03, DSGN-04
**Success Criteria** (what must be TRUE):

  1. En thème clair, l'utilisateur voit une identité blanche, bleu profond et accents verts sur les écrans existants
  2. ~~Les niveaux de risque grave, modéré et faible ont la même couleur sur tous les écrans qui les affichent~~ Remplacé par la phase 09.1 (D-02) : le danger réel est affiché seul, sans niveau
  3. En passant au thème sombre, l'utilisateur retrouve la même identité avec des textes et boutons lisibles
  4. Les écrans partagent les mêmes tailles de texte et les mêmes marges
  5. Les cartes, boutons, puces, badges de risque et en-têtes viennent de composants partagés, et les écrans existants les utilisent déjà là où ils remplacent un équivalent

**Plans**: 9 plans
Plans:
**Wave 1**

- [x] 07-01-PLAN.md — Tokens (couleurs, espacements, rayons), typographie Inter, RiskLevel/RiskColors, AppTheme clair/sombre, branchement main.dart (vague 1)

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 07-02-PLAN.md — Police Inter embarquée + licence OFL, déclaration pubspec (vague 2)
- [x] 07-03-PLAN.md — Composants partagés AppCard/AppButton/AppChip/AppBadge/RiskBadge/SectionHeader + helpers de test pumpThemed et style_scan (vague 2)

**Wave 3** *(blocked on Wave 2 completion)*

- [x] 07-04-PLAN.md — Migration RappelCard, squelettes, résultat de scan, scanner (vague 3)
- [x] 07-05-PLAN.md — Migration recherche (carte partagée) et panneau de filtres (vague 3)
- [x] 07-06-PLAN.md — Migration accueil et catégories (vague 3)
- [x] 07-07-PLAN.md — Migration fiche détail, favoris, liste par catégorie (vague 3)
- [x] 07-08-PLAN.md — Migration onboarding, contact, À propos, alertes, widgets d'état (vague 3)

**Wave 4** *(blocked on Wave 3 completion)*

- [x] 07-09-PLAN.md — Garde globale anti-styles en dur, suite complète, validation visuelle clair/sombre (vague 4)

**UI hint**: yes

### Phase 8: Nouvel accueil

**Goal**: L'utilisateur trouve dès l'ouverture de l'app les actions et informations les plus utiles : chercher, voir les dernières alertes, scanner et suivre ses alertes
**Depends on**: Phase 7
**Requirements**: HOME-01, HOME-02, HOME-03, HOME-04
**Success Criteria** (what must be TRUE):

  1. L'utilisateur voit une barre de recherche mise en avant en haut de l'accueil et lance une recherche en un geste
  2. L'utilisateur voit les dernières alertes sous forme de cartes soignées dès l'ouverture
  3. L'utilisateur lance le scan d'un produit depuis l'accueil, sans changer d'onglet
  4. L'utilisateur voit un résumé de « Mes alertes suivies » avec le nombre de nouveautés par marque ou catégorie

**Plans**: 8 plans
Plans:
**Wave 1**

- [x] 08-01-PLAN.md — Lus observables (revision + readIdsProvider), provider par suivi et résumé trié, Fil branché sur les lus
- [x] 08-02-PLAN.md — Navigation partagée (onglet + sous-onglet Alertes), MainScreen et TabController d'AlertesScreen
- [x] 08-03-PLAN.md — En-tête repliable avec recherche épinglée et scan en suffixe, AppMenu(iconColor), repli de SectionHeader
- [x] 08-04-PLAN.md — Blocs de présentation : carte des dernières alertes, rangée des catégories, icônes, carte de notifications

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 08-05-PLAN.md — État partagé des notifications (passerelle injectable, observateur OneSignal) et interrupteur dans Alertes
- [x] 08-06-PLAN.md — Résumé « Mes alertes suivies » et page de liste d'un seul suivi

**Wave 3** *(blocked on Wave 2 completion)*

- [x] 08-07-PLAN.md — Assemblage du nouvel accueil (CustomScrollView) et adaptation des tests d'accueil

**Wave 4** *(blocked on Wave 3 completion)*

- [x] 08-08-PLAN.md — Tests d'intégration MainScreen (recherche, scan, suivis, notifications) et porte de fin de phase
**UI hint**: yes

### Phase 9: Refonte des écrans

**Goal**: Tous les écrans de l'app, au-delà de l'accueil, adoptent le nouveau design de façon cohérente
**Depends on**: Phase 8
**Requirements**: SCRN-01, SCRN-02, SCRN-03, SCRN-04
**Success Criteria** (what must be TRUE):

  1. L'utilisateur voit les listes de rappels, les filtres et les résultats de recherche au nouveau design
  2. L'utilisateur voit la page de détail d'un rappel (risque, dates, lots, actions) au nouveau design
  3. L'utilisateur voit les abonnements, « Mes alertes » et les favoris au nouveau design
  4. L'utilisateur voit le scanner et son résultat, l'écran À propos, le contact et l'onboarding au nouveau design

**Plans**: 8 plans
Plans:
**Wave 1**

- [x] 09-01-PLAN.md — StateMessage, ContentWidth, AppButtonVariant.destructive, repli de SectionHeader selon la place (D-07-2)
- [x] 09-02-PLAN.md — Carte de rappel partagée (RappelCardLayout, vignette à gauche) et RappelCardShimmer aligné (D-01)
- [x] 09-03-PLAN.md — Correctifs de l'accueil : chargement de « Rafraîchir », titre sous la barre d'état, texte indicatif court (D-07-3/4/5)

**Wave 2** *(blocked on Wave 1 completion)*

- [x] 09-04-PLAN.md — Liste par catégorie, panneau de filtres et écran Catégories (SCRN-01)
- [x] 09-05-PLAN.md — Écran de recherche : barre, résultats, historique et états (SCRN-01)
- [x] 09-06-PLAN.md — Détail d'un rappel : ordre des blocs, RiskBadge, barre d'actions unique (SCRN-02)
- [x] 09-07-PLAN.md — Fil, liste d'un suivi (D-07-1), abonnements et favoris (SCRN-03)

**Wave 3** *(blocked on Wave 2 completion)*

- [x] 09-08-PLAN.md — Scanner et résultat, À propos, Contact, onboarding (SCRN-04) et porte de fin de phase
**UI hint**: yes

### Phase 09.1: Correctifs bloquants avant finitions (INSERTED)

**Goal:** L'utilisateur peut ouvrir les documents officiels, identifier son produit (lots, codes-barres, dates) et lit le danger réel, sans information fausse ni bouton recouvert
**Requirements**: B1 à B5 de 09-UI-REVIEW.md (voir 09.1-CONTEXT.md)
**Depends on:** Phase 9
**Success Criteria** (what must be TRUE):

  1. « Fiche officielle » et « Affichette PDF » s'ouvrent sur Android 11+, ou un message dit que l'ouverture a échoué
  2. La fiche affiche les numéros de lot, codes-barres et dates avec le bon libellé
  3. Le danger réel est affiché en entier, sans niveau déduit, et le filtre par niveau n'existe plus
  4. « Actualiser » ne recouvre pas la pagination à 360 dp, et une recherche sans résultat affiche un message exact

**Plans:** 3/3 plans complete

Plans:
- [x] 09.1-01-PLAN.md — Danger réel seul : séparation sur « | », badge neutre, niveaux et filtre retirés (vague 1)
- [x] 09.1-02-PLAN.md — Fiche : lots, codes-barres et dates ; liens officiels et message d'échec (vague 2)
- [x] 09.1-03-PLAN.md — Liste par catégorie : « Actualiser » dégagé et message de recherche exact (vague 3)

### Phase 10: Finitions et accessibilité

**Goal**: L'app est homogène dans ses états, correctement rédigée, accessible à tous et agréable grâce à des animations sobres
**Depends on**: Phase 9
**Requirements**: POLISH-01, POLISH-02, POLISH-03, POLISH-04
**Success Criteria** (what must be TRUE):

  1. L'utilisateur voit les mêmes états de chargement, de liste vide et d'erreur sur tous les écrans
  2. L'utilisateur lit des libellés correctement accentués, la même version d'application sur l'accueil et À propos, et une description d'À propos exacte
  3. L'utilisateur dispose d'un contraste conforme AA, de cibles tactiles d'au moins 48 dp, d'un texte agrandi qui reste utilisable et de libellés lus correctement par un lecteur d'écran
  4. L'utilisateur voit des transitions et micro-animations sobres, qui se réduisent quand l'option système « réduire les animations » est activée

**Plans**: 5 plans

Plans:
- [x] 10-01-PLAN.md — Version 2.1.0, À propos, accords, dates, catégories et textes Material en français (vague 1)
- [x] 10-02-PLAN.md — États de chargement, vide, erreur et hors ligne homogènes, scanner compris (vague 2)
- [x] 10-03-PLAN.md — Lecteur d'écran, contraste et cibles tactiles (vague 3)
- [x] 10-04-PLAN.md — Texte à 200 % et audit d'accessibilité de tous les écrans (vague 4)
- [x] 10-05-PLAN.md — Animations sobres, réduction des animations et porte de fin de phase (vague 5)

**UI hint**: yes

## Progress

| Phase | Milestone | Plans | Status | Completed |
|-------|-----------|-------|--------|-----------|
| 1. Recherche & Filtres | v2.0 | 4/4 | Complete | 2026-12-06 |
| 2. Refactoring & Qualité Technique | v2.0 | 4/4 | Complete | 2026-12-06 |
| 3. Alertes Personnalisées | v2.0 | 4/4 | Complete | 2026-12-06 |
| 4. Mode Offline | v2.0 | 16/16 | Complete | 2026-12-06 |
| 5. Widget Home Screen Android | v2.0 | 6/6 | Complete | 2026-12-06 |
| 6. Tests & Qualité Finale | v2.0 | 3/3 | Complete | 2026-12-06 |
| 7. Système de design | v2.1 | 9/9 | Complete    | 2026-12-06 |
| 8. Nouvel accueil | v2.1 | 8/8 | Complete    | 2026-12-07 |
| 9. Refonte des écrans | v2.1 | 8/8 | Complete    | 2026-12-08 |
| 09.1. Correctifs bloquants avant finitions | v2.1 | 3/3 | Complete | 2026-12-08 |
| 10. Finitions et accessibilité | v2.1 | 5/5 | Complete    | 2026-12-08 |
