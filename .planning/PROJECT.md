# VigilConso v2.0

## What This Is

VigilConso est une application Flutter mobile (Android/iOS) et web qui permet aux consommateurs français de suivre les rappels de produits publiés par la DGCCRF via l'API gouvernementale RappelConso (data.economie.gouv.fr). L'app n'est pas encore publiée sur les stores — cette milestone vise à atteindre une qualité publiable (v2.0).

**État actuel (v2.1 livrée le 2026-12-09) :** v2.0 (recherche, alertes, offline, widget Android, Riverpod) plus un design complet : thème clair et sombre, nouvel accueil, écrans refondus, états homogènes, accessibilité (libellés, 200 %, animations réduites), danger réel affiché seul, liens officiels, lots et dates. 936 tests et `flutter analyze` à 0 issue. Les essais sur appareil (22 scénarios, TalkBack/VoiceOver, thème sombre à l'œil) restent à faire. L'app n'est pas encore publiée : il reste les prérequis store (voir Active).

## Core Value

Permettre à n'importe quel consommateur français d'être alerté rapidement et sans friction quand un produit qu'il utilise fait l'objet d'un rappel.

## Next Milestone Goals

À définir avec `/gsd-new-milestone`. Pistes : essais sur appareil, scan vers fiche (défaut restant de l'audit v2.1), qualité technique (TECH-01), préparation store.

## Requirements

### Validated

- ✓ Parcourir les rappels par catégorie (10 catégories) — existant
- ✓ Page de détail d'un rappel (images, risques, lien officiel, partage) — existant
- ✓ Favoris locaux (sauvegarder / supprimer des rappels) — existant
- ✓ Scan de code-barres (caméra + lookup par GTIN) — existant
- ✓ Flux d'onboarding, mode sombre / clair (Material 3), backend newsletter Node.js — existant
- ✓ Recherche globale, autocomplétion, historique, filtres risque / date / marque, tri, statut lu / non-lu — v2.0 (Phase 1)
- ✓ Détails enrichis, shimmer homogène, navigation cohérente — v2.0 (Phase 2)
- ✓ Refactoring : modèle `Rappel`, Riverpod, utilitaires extraits, scanner API v2.1, contact réel, OneSignal via `--dart-define`, favoris sérialisés, cycle de vie de la caméra — v2.0 (Phase 2, TECH-02 à TECH-10)
- ✓ Alertes personnalisées marques / catégories, fil « Mes alertes », indicateur d'état de synchro — v2.0 (Phase 3-4)
- ✓ Mode offline : cache SQLite (drift), synchro en arrière-plan, repli local — v2.0 (Phase 4)
- ✓ Tests unitaires et widget, `flutter analyze` à 0 issue (TECH-11 à TECH-13) — v2.0 (Phase 6)

### Active

**À valider sur appareil (code livré en v2.0)**
- [ ] Notification push réelle sur correspondance marque / catégorie, au premier plan et en arrière-plan (ALRT-03)
- [ ] Widget Android : ajout depuis le sélecteur et clic vers la fiche (WDGT-01 à 03, UAT phase 5)
- [ ] Contrôles de la phase 4 : migration, mode avion, job de fond, premier lancement hors ligne, web hors ligne

**À valider sur appareil (design v2.1)**
- [ ] Scénarios des `*-HUMAN-UAT.md` des phases 8, 9, 09.1 et 10 (22), thème sombre à l'œil, TalkBack / VoiceOver
- [ ] Le résultat du scan n'ouvre pas la fiche (URL en texte seulement)

**Qualité technique**
- [ ] Typage complet des écrans avec `Rappel` : retirer `dynamic` / `Map` de la page de détail, de l'accueil et des favoris (TECH-01, écart accepté en v2.0)
- [ ] Traiter les warnings de la revue de code de la phase 6 (`parseDate` qui accepte `31/13/2026`, `getFavorites` sur JSON corrompu, chargements concurrents de l'accueil)
- [ ] Ajouter une CI `flutter analyze` / `flutter test`

**Préparation store**
- [ ] Choisir l'identifiant d'application définitif (`com.example.vigilconso` est refusé par le Play Store ; un renommage casse les abonnements push existants)
- [ ] Créer un keystore de release hors dépôt, accepter les licences SDK
- [ ] Widget iOS (WidgetKit) et vérification iOS

### Out of Scope

- Authentification / comptes utilisateurs — l'API gouvernementale est publique, aucun besoin de compte
- Monétisation (publicités, abonnement premium) — pas l'objectif de cette version
- Publication effective sur les stores (Play Store / App Store) — objectif = être publiable, pas publier
- Desktop (Linux, Windows, macOS) — stubs présents mais cibles secondaires, pas prioritaires
- Internationalisation multi-langue — app ciblée FR uniquement

## Context

**Codebase :** app Flutter (`lib/`, environ 10 500 lignes Dart, 58 fichiers de test) + backend newsletter Node.js (`newsletter-api/`). Architecture : Riverpod (providers), services, cache SQLite via drift, synchro en arrière-plan avec Workmanager. Analyse détaillée dans `.planning/codebase/`.

**Livré en v2.0 :** voir `.planning/MILESTONES.md`. Archives dans `.planning/milestones/` (v2.0 et v2.1) (roadmap, exigences, audit).

**Dette connue :** voir Active et `STATE.md` (Deferred Items). Sécurité : API newsletter sans rate limiting ni auth sur les endpoints write.

## Constraints

- **Tech Stack:** Flutter (Dart 3.x) — pas de changement de framework
- **API:** Dépendance à l'API publique data.economie.gouv.fr v2.1 — pas de contrôle sur la disponibilité
- **State Management:** Riverpod (adopté en v2.0)
- **Stores:** signature release Android toujours en clé debug et identifiant `com.example.vigilconso` — à adresser avant publication
- **Locale:** Application en français, pour le marché français

## Key Decisions

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Riverpod pour la migration state management | Meilleure testabilité, séparation logique/UI, écosystème Flutter mature | ✓ Good — adopté, 403 tests |
| SQLite via `drift` pour la BDD locale offline | Type-safe, génération de code, performant vs Hive (pas typé) | ✓ Good — cache et repli local livrés |
| Widget home screen — Android uniquement d'abord | iOS HomeKit widget plus complexe, priorité à Android | ✓ Good — livré, UAT appareil en attente |
| TECH-01 : typage complet des écrans reporté en v2.1 | Favoris et cache stockés en `Map` ; refactor à tester à part | ⚠️ Revisit — toujours reporté |
| v2.1 : danger réel affiché seul, sans niveaux grave / modéré / faible | Les niveaux étaient inventés, pas dans les données officielles | ✓ Good — phase 09.1 |
| v2.1 : clôture avant les essais sur appareil | Choix de l'utilisateur le 2026-12-09 | — Pending |

## Evolution

Ce document évolue à chaque transition de phase et à chaque milestone.

**Après chaque transition de phase** (via `/gsd-transition`):
1. Requirements invalidés ? → Déplacer vers Out of Scope avec raison
2. Requirements validés ? → Déplacer vers Validated avec référence de phase
3. Nouveaux requirements émergés ? → Ajouter dans Active
4. Décisions à logger ? → Ajouter dans Key Decisions
5. "What This Is" toujours exact ? → Mettre à jour si dérivé

**Après chaque milestone** (via `/gsd-complete-milestone`):
1. Revue complète de toutes les sections
2. Core Value check — toujours la bonne priorité ?
3. Audit Out of Scope — raisons toujours valides ?
4. Mettre à jour Context avec l'état actuel

---
*Last updated: 2026-12-09 after v2.1 milestone*
