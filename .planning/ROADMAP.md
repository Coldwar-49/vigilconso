# Roadmap: VigilConso v2.0

**Created:** 2026-06-16
**Phases:** 6 | **Requirements:** 38 | **Coverage:** 100% ✓

---

## Phase Overview

| # | Phase | Goal | Requirements | Success Criteria |
|---|-------|------|--------------|-----------------|
| 1 | ~~Recherche & Filtres~~ ✅ | L'utilisateur peut trouver n'importe quel rappel en quelques secondes | SRCH-01 à SRCH-08, UX-01 | 5/5 ✅ |
| 2 | Refactoring & Qualité Technique | Code propre, typé, sans duplications, architecture Riverpod | TECH-01 à TECH-10, UX-02 à UX-04 | 4 |
| 3 | Alertes Personnalisées | L'utilisateur est notifié automatiquement pour ses marques/catégories suivies | ALRT-01 à ALRT-05, UX-05 | 4 |
| 4 | Mode Offline | 8/16 | In Progress|  |
| 5 | Widget Home Screen | 6/6 | Complete    | 2026-12-06 |
| 6 | Tests & Qualité Finale | L'app est testée et prête pour publication v2.0 | TECH-11 à TECH-13 | 3 |

---

## Phase Details

### Phase 1: Recherche & Filtres

**Goal:** L'utilisateur peut trouver n'importe quel rappel en quelques secondes — recherche globale, filtres, historique, tri.

**UI hint:** yes

**Requirements:**
- SRCH-01: Recherche globale toutes catégories (améliorer l'existant)
- SRCH-02: Suggestions / autocomplétion marques et produits
- SRCH-03: Historique des recherches récentes
- SRCH-04: Filtre par niveau de risque
- SRCH-05: Filtre par plage de dates
- SRCH-06: Filtre par marque / mot-clé
- SRCH-07: Statut lu / non-lu
- SRCH-08: Tri des listes (date + pertinence)
- UX-01: Cartes style Google News *(livré — déjà intégré)*

**Success criteria:**
1. L'utilisateur peut chercher "Nutella" et voir les résultats de toutes les catégories en moins de 3 secondes
2. En tapant dans la barre de recherche, des suggestions apparaissent après 2 caractères
3. Les recherches récentes sont visibles et cliquables dans l'historique
4. Les filtres (risque, date, marque) réduisent visiblement les résultats de la liste
5. Un rappel peut être marqué lu/non-lu avec persistance entre sessions

**Plans:** 4 plans

**Status:** ✅ Complete (2026-06-18) | Verification: human_needed (5/5 implemented, device testing pending)

Plans:
- [x] 01-01-PLAN.md — Recherche globale + SearchScreen (correction bypass cache, wave 1)
- [x] 01-02-PLAN.md — FilterPanel (filtres avancés + tri, wave 2)
- [x] 01-03-PLAN.md — Historique + autocomplétion (wave 2, parallèle avec Plan 2)
- [x] 01-04-PLAN.md — Statut lu/non-lu (badge NON LU + persistance, wave 2, parallèle)

---

### Phase 2: Refactoring & Qualité Technique

**Goal:** Codebase propre — modèle typé, architecture Riverpod, zéro duplication, bugs critiques corrigés.

**UI hint:** no

**Requirements:**
- TECH-01: Modèle `Rappel` typé avec `fromJson`
- TECH-02: Migration Riverpod (providers pour services)
- TECH-03: Extraction `_proxiedUrl()` → `image_utils.dart`
- TECH-04: Extraction `_parseDate()` → `date_utils.dart`
- TECH-05: `RappelListScreen` délègue à `RappelService`
- TECH-06: Barcode scanner → API v2.1
- TECH-07: Formulaire de contact → API réelle
- TECH-08: OneSignal App ID → `--dart-define`
- TECH-09: Race condition favoris corrigée
- TECH-10: Cycle de vie caméra `IndexedStack` corrigé
- UX-02: Page de détail enrichie (lots, dates clés, actions)
- UX-03: Navigation repensée
- UX-04: Shimmer homogène sur tous les écrans

**Success criteria:**
1. `flutter analyze` retourne 0 issues sur tout le projet
2. Plus aucune utilisation de `dynamic` pour les données de rappel — tout est typé `Rappel`
3. Le barcode scanner retourne des résultats via l'API v2.1 (test avec un EAN existant)
4. Le formulaire de contact envoie réellement un email (vérifiable dans le backend)

**Plans:** 4 plans

Plans:
- [ ] 02-01-PLAN.md — Rappel model (fromJson) + image_utils + date_utils + Wave 0 test stubs (wave 1)
- [ ] 02-02-PLAN.md — Riverpod providers + ProviderScope + screen migration + navigation (wave 2)
- [ ] 02-03-PLAN.md — Bug fixes: barcode v2.1, contact form /contact, Lock race condition, camera lifecycle (wave 2, parallèle avec Plan 02)
- [ ] 02-04-PLAN.md — Page de détail enrichie (dates, lots, action bar sticky) + shimmer homogène (wave 3)

---

### Phase 3: Alertes Personnalisées

**Goal:** L'utilisateur reçoit automatiquement des notifications pour les rappels qui le concernent.

**UI hint:** yes

**Requirements:**
- ALRT-01: Suivre des marques
- ALRT-02: Suivre des catégories
- ALRT-03: Notification push lors d'un match
- ALRT-04: Gestion des abonnements (CRUD)
- ALRT-05: Fil dédié aux rappels suivis
- UX-05: Indicateur cache vs. temps réel

**Success criteria:**
1. L'utilisateur peut ajouter "Nestlé" à ses marques suivies depuis la page de détail d'un rappel
2. Un rappel Nestlé existant apparaît dans le fil "Mes alertes"
3. L'écran de gestion des abonnements liste marques et catégories suivies
4. L'indicateur de fraîcheur des données est visible sur la liste principale

**Plans:** 4 plans

Plans:
- [x] 03-01-PLAN.md — Subscriptions model + SubscriptionService + subscriptionProvider + Wave 0 test stubs (wave 1)
- [x] 03-02-PLAN.md — mesAlertesProvider (derived filter) + AlertesScreen CRUD + MesAlertesScreen + 5th nav tab (wave 2)
- [x] 03-03-PLAN.md — OneSignal foreground listener + matchesSubscriptions pure function (wave 2, parallel)
- [x] 03-04-PLAN.md — CacheIndicator (UX-05) + isFromCacheProvider + "Suivre cette marque" button (wave 3)

---

### Phase 4: Mode Offline

**Goal:** L'app reste utilisable sans connexion — les rappels récents sont disponibles localement.

**UI hint:** no

**Requirements:**
- OFFL-01: Consultation offline des rappels récents
- OFFL-02: Sync en arrière-plan
- OFFL-03: Indicateur date de dernière sync
- OFFL-04: BDD locale SQLite (drift) — 30 jours d'historique

**Success criteria:**
1. En mode avion, les rappels chargés lors de la session précédente sont accessibles
2. La date de dernière synchronisation est visible sur l'écran d'accueil
3. L'app se synchronise automatiquement au retour de la connexion (sans action utilisateur)
4. La BDD locale contient les rappels des 30 derniers jours après la première sync complète

**Plans:** 8/16 plans executed

Plans:
**Wave 1**
- [x] 04-01-PLAN.md — Wave 0 : APK de référence sauvegardé, toolchain Android, paquets offline, assets web drift, build APK prouvé

**Wave 2** *(blocked on Wave 1 completion)*
- [x] 04-02-PLAN.md — Base `drift` (schéma, code généré commité, export du schéma v1 + test de schéma), `LocalRappelStore`, normalisation GTIN
- [x] 04-03-PLAN.md — Bugs B3 (clé favoris unique) et B4 (`Rappel.toJson` garde tous les champs)
- [x] 04-04-PLAN.md — `SyncStatus`, format de date D-16, `SyncStatusBar` (priorité synchro > échec > hors ligne), écran premier lancement D-08
- [x] 04-05-PLAN.md — Stockage d'images épinglé, `OfflineImage`, parseur d'URL partagé

**Wave 3** *(blocked on Wave 2 completion)*
- [x] 04-06-PLAN.md — `SyncService` : instantané 30 jours, purge, images (rétention, préchargement Wi-Fi)
- [x] 04-07-PLAN.md — `RappelService` réseau d'abord + repli BDD (liste, recherche, Fil, accueil), signal « Fil depuis la BDD », bug B1
- [x] 04-08-PLAN.md — Scanner : bug B2 (zéros initiaux), recherche locale, « Vérification incomplète hors ligne »

**Wave 4** *(blocked on Wave 3 completion)*
- [x] 04-09-PLAN.md — Connectivité, `SyncController` (lancement, reprise, retour réseau sans limite de 5 min, forçage), bandeau
- [x] 04-10-PLAN.md — Tâche de fond workmanager 6 h, manifeste et exclusions de sauvegarde, config iOS

**Wave 5** *(blocked on Wave 4 completion)*
- [x] 04-11-PLAN.md — (vague 5) Shell (init, déclencheurs, écran D-08 seulement sans réseau) et accueil BDD d'abord avec date de synchro

**Wave 6** *(blocked on Wave 5 completion)*
- [x] 04-12-PLAN.md — (vague 6) Liste et Fil : bandeau/date, mention 30 jours et état vide hors ligne, synchro forcée, retrait de `CacheIndicator`

**Wave 7** *(blocked on Wave 6 completion)*
- [x] 04-13-PLAN.md — (vague 7) Recherche hors ligne avec mention « 30 derniers jours », y compris sans résultat

**Wave 8** *(blocked on Wave 7 completion)*
- [x] 04-14-PLAN.md — (vague 8) Favoris, fiche et cartes : photos hors ligne, téléchargement à l'ajout (D-19)

**Wave 9** *(blocked on Wave 8 completion)*
- [x] 04-15-PLAN.md — (vague 9) Enrichissement des anciens favoris par id sans perte, déclenché par une synchro réussie de la session

**Wave 10** *(blocked on Wave 9 completion)*
- [x] 04-16-PLAN.md — (vague 10) Porte de phase : partie automatique verte ; vérification sur appareil Android reportée par l'utilisateur

---

### Phase 5: Widget Home Screen Android

**Goal:** L'utilisateur voit le dernier rappel depuis son écran d'accueil Android sans ouvrir l'app.

**UI hint:** yes

**Requirements:**
- WDGT-01: Widget Android affichant le dernier rappel
- WDGT-02: Widget affiche titre, catégorie, date
- WDGT-03: Appui widget → page de détail dans l'app

**Success criteria:**
1. Le widget est disponible dans le sélecteur de widgets Android
2. Le widget affiche le titre et la date du rappel le plus récent
3. Appuyer sur le widget ouvre la page de détail du rappel correspondant dans l'app
4. Le widget se met à jour automatiquement (toutes les heures) — *Déviation acceptée (05-CONTEXT D-01/D-02) : réaffichage natif horaire (updatePeriodMillis=3600000) depuis la base locale ; données rafraîchies par la synchro de fond Workmanager toutes les 6 h et à chaque synchro au premier plan. Retard API max ~6 h accepté par l'utilisateur.*

**Plans:**6/6 plans complete
1. Intégration `home_widget` — configuration Android AppWidget
2. Layout XML du widget (titre, catégorie, date, icône)
3. Service de mise à jour du widget (déclenché par la sync offline)
4. Deep link widget → `RappelDetailsPage`
5. 05-05-PLAN.md — (gap CR-01) locale fr_FR dans l'isolate Workmanager, échec du refresh observable, déviation de fréquence SC4 consignée
6. 05-06-PLAN.md — (gap WR-01/02/03) refresh sur synchro ignorée, lien widget mémorisé pendant l'onboarding, erreurs journalisées

---

### Phase 6: Tests & Qualité Finale

**Goal:** L'app est correctement testée et prête pour soumission sur les stores.

**UI hint:** no

**Requirements:**
- TECH-11: Tests unitaires (`RappelService`, `FavoritesService`, modèle `Rappel`)
- TECH-12: Tests widget (`HomeScreen`, `RappelListScreen`, `RappelDetailsPage`)
- TECH-13: Suppression du widget_test.dart factice

**Success criteria:**
1. `flutter test` passe à 100% avec couverture des services principaux
2. Les tests widget couvrent les états loading, error, et data pour les 3 écrans principaux
3. Aucun test factice (counter app) dans la suite de tests
4. `flutter analyze` retourne 0 issues sur l'ensemble du projet

**Plans:** 3 plans

Plans:
- [ ] 06-01-PLAN.md — Tests unitaires `RappelService` (HTTP/cache/parseDate), `FavoritesService`, suppression de `widget_test.dart`
- [ ] 06-02-PLAN.md — Tests widget loading/error/data `HomeScreen`, `RappelListScreen`, `RappelDetailsPage`
- [ ] 06-03-PLAN.md — `withValues`, analyze 0 issue, couverture, rapport de préparation release

---

## Dependency Graph

```
Phase 1 (Recherche) ──→ Phase 2 (Refactoring) ──→ Phase 3 (Alertes)
                                    │                      │
                                    └──────────────────────┤
                                                           ↓
                                                    Phase 4 (Offline)
                                                           │
                                                           ↓
                                                    Phase 5 (Widget)
                                                           │
                                                           ↓
                                                    Phase 6 (Tests)
```

Phase 1 et Phase 2 peuvent être lancées en parallèle si nécessaire (elles touchent des fichiers distincts en majorité). Phase 3, 4, 5, 6 sont séquentielles.

---

*Roadmap created: 2026-06-16*
*Plans Phase 1 created: 2026-06-17*
*Plans Phase 2 created: 2026-06-18*
