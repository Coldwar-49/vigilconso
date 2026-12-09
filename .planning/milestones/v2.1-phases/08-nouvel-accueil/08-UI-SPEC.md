---
phase: 8
slug: nouvel-accueil
status: approved
reviewed_at: 2026-12-07
shadcn_initialized: false
preset: none
created: 2026-12-07
---

# Phase 8 — UI Design Contract

> Contrat visuel et d'interaction du nouvel accueil (HOME-01 à HOME-04). Produit par gsd-ui-researcher, vérifié par gsd-ui-checker.
> Sources : « D-xx » = `08-CONTEXT.md` ; « P7 » = code de `lib/design/` ; « défaut » = choix du chercheur, modifiable.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none (Flutter : shadcn sans objet) |
| Preset | not applicable |
| Component library | Material 3 + composants partagés `lib/design/design.dart` (`AppCard`, `AppButton`, `AppBadge`, `SectionHeader`, `AppChip`) |
| Icon library | Material Icons (`Icons.*`) |
| Font | Inter embarquée (`AppTypography`, P7) |

Règle : aucun style ni composant brut en dur dans `lib/screens` et `lib/widgets` (garde `test/design/no_hardcoded_style_test.dart`). Les dimensions propres à l'accueil (vignette, extensions de l'en-tête) sont des constantes nommées.

---

## Spacing Scale

Tokens `AppSpacing` existants (les noms du projet font foi, `md` = 12) :

| Token | Value | Usage sur l'accueil |
|-------|-------|---------------------|
| xs | 4px | Écart icône / libellé de catégorie, entre lignes d'une carte d'alerte |
| sm | 8px | Entre cartes d'alerte, marges verticales de la barre de recherche |
| md | 12px | Padding des cartes d'alerte, écart vignette / texte, en-tête de section vers contenu |
| lg | 16px | Marge horizontale de la page et de l'en-tête, padding horizontal des lignes de suivi, padding des cartes d'invitation et de notifications |
| xl | 24px | Écart entre sections, marge basse de page |
| xxl | 32px | Non utilisé entre sections (remplacé par 24) |
| xxxl | 48px | Hauteur de la ligne titre, de la barre de recherche et des cibles tactiles |

Rayons `AppRadius` : cartes `lg` (20, hérité du thème), barre de recherche `pill`, vignette `sm` (8), tuile de catégorie `md` (12).

Exceptions : vignette d'alerte 80 x 80 ; ligne de suivi de hauteur minimale 56 ; largeur minimale d'une catégorie 72 ; `xxs` (2) uniquement à l'intérieur des badges partagés existants (`md` = 12 et `xxs` = 2 sont hérités de la phase 7 ; ne pas étendre `xxs` à de nouveaux usages).

Toutes les cartes de l'accueil passent `margin: EdgeInsets.zero` (la marge par défaut du `cardTheme` s'ajouterait à la marge de page).

---

## Typography

Quatre tailles (12, 14, 16, 22) et deux graisses (400, 600) pour le texte écrit par cette phase, plus les graisses héritées 700 et 800 :

| Role | Style du thème | Size | Weight | Line Height | Usage |
|------|----------------|------|--------|-------------|-------|
| Body | `bodyLarge` | 16px | 400 | 1.5 | Saisie de recherche, nom d'un suivi |
| Body secondaire | `bodyMedium` | 14px | 400 | 1.43 | Slogan, texte indicatif de recherche, textes d'invitation, notifications, états |
| Label | `bodySmall` | 12px | 400 | 1.33 | Marque, date, libellé de catégorie, mentions hors ligne des suivis |
| Titre de carte | `titleSmall` | 14px | 600 | 1.43 | Titre d'une carte d'alerte ; boutons (`labelLarge`, même métrique) |
| Heading | `titleLarge` | 22px | 700 (hérité) | 1.27 | « VigilConso » et titres de section |

Exceptions héritées des composants partagés, à ne pas modifier dans cette phase : `titleLarge` en 700 (`SectionHeader`), `AppBadge` en 11px / 800.

« VigilConso » passe de `headlineMedium` (28px) à `titleLarge` (D-01 : en-tête compact). Supprimer les `copyWith(fontWeight: ...)` propres à l'accueil actuel.

---

## Color

| Role | Value (clair / sombre) | Usage |
|------|------------------------|-------|
| Dominant (60%) | `#F6F8FC` / `#0B1426` (`scaffoldBackgroundColor`) | Fond de page |
| Secondary (30%) | `#FFFFFF` / `#121E36` (`surface`) | Cartes, barre de recherche, barre de navigation |
| Accent (10%) | `#0B3D91` / `#8FB4FF` (`primary`) | Liste ci-dessous |
| Destructive | `#B3261E` / `#FFB4AB` (`error`) | Message d'erreur uniquement ; aucune action destructive |

Accent réservé à : départ du dégradé d'en-tête, bouton d'activation (notifications, invitation), liens « Voir tout », « Toutes les catégories » et « Rafraîchir », contour « Voir tous les rappels », pastille de compteur > 0, badge « NOUVEAU », icônes de catégorie, icône de scan, bouton de retour en haut, barre d'accent de `SectionHeader`.

Autres règles :
- En-tête : dégradé existant `primary` vers `secondary` (`#17784B` / `#6FD3A0`), texte `onPrimary`. Le vert n'apparaît que dans ce dégradé.
- Barre d'état : icônes claires en thème clair, **icônes sombres en thème sombre** (le dégradé sombre est pâle ; le `SystemUiOverlayStyle.light` fixe actuel est à corriger).
- Rouge et orange réservés au risque et aux erreurs (P7 D-02) : les compteurs de suivi ne sont jamais rouges.
- Compteur à 0 : fond `surfaceContainerHighest`, texte `onSurfaceVariant`.

---

## Structure de la page

Point focal : la barre de recherche sur le dégradé.

`RefreshIndicator` > `CustomScrollView` (`AlwaysScrollableScrollPhysics`), dans cet ordre (D-04) :

| # | Bloc | Visibilité |
|---|------|------------|
| 1 | En-tête repliable avec barre de recherche épinglée | Toujours |
| 2 | `SyncStatusBanner` (déplacé en tête de contenu, pleine largeur) | Selon l'état de synchronisation |
| 3 | « Mes alertes suivies » ou carte d'invitation | Toujours |
| 4 | « Dernières alertes » + « Voir tous les rappels » | Toujours |
| 5 | « Catégories » | Toujours |
| 6 | Carte « Alertes instantanées » | Notifications désactivées seulement (D-07) |

Supprimés : badge « v1.1.0 » (D-01), bouton « Scanner un produit » (D-03), grille « Fonctionnalités » (D-06), carrousel, son `Timer` et son `PageController` (D-12), bandeau « X nouvelles alertes depuis votre dernière visite » (D-13).

Sur écran large, le contenu des blocs 3 à 6 et la barre de recherche sont centrés avec une largeur maximale de 640 (défaut).

---

## Contrats de composants

### 1. En-tête et recherche (HOME-01, HOME-03 ; D-01 à D-03)

Un seul `SliverPersistentHeader` épinglé (`pinned: true`), un seul fond en dégradé.

| État | Hauteur (hors barre d'état) | Contenu |
|------|-----------------------------|---------|
| Déplié | 140 | Ligne titre 48 (bouclier 24, « VigilConso », `AppMenu` à droite) ; slogan 20 ; écart 8 ; bloc recherche 64 |
| Replié | 64 | Bloc recherche seul (8 + champ 48 + 8) |

- Repli lié directement au défilement : titre, menu et slogan remontent et s'estompent. Aucune animation autonome, aucun accrochage.
- Titre et menu estompés ne reçoivent plus de toucher. Le menu redevient accessible en remontant.
- Les hauteurs suivent `MediaQuery.textScalerOf` : aucun débordement à 200 %. Slogan sur 1 ligne avec ellipse.
- Champ : forme `pill`, fond `surface`, icône loupe à gauche (décorative), hauteur minimale 48, `TextInputAction.search`.
- Soumission au clavier : ouvre `SearchScreen(initialQuery: q)` puis vide le champ. Saisie vide ou espaces : rien.
- Suffixe : `IconButton` `Icons.qr_code_scanner`, 48 x 48, infobulle « Scanner un code-barres », ouvre `BarcodeScannerPage` par `Navigator.push`. Il remplace la flèche d'envoi actuelle.

### 2. Mes alertes suivies (HOME-04 ; D-08 à D-11)

`SectionHeader('Mes alertes suivies')`, puis une `AppCard` sans padding.

Ligne (toute la largeur cliquable, séparées par un `Divider` sans espace ajouté) :

`[icône 24] [nom, 1 ligne, ellipse] ........ [pastille] [chevron_right]`

- Icône : `storefront_outlined` pour une marque, icône de `AppConstants.categoryIcons` pour une catégorie.
- Nom : marque telle que saisie ; catégorie via `AppConstants.categories[key]`.
- Pastille : `AppBadge` avec le nombre de rappels non lus de ce suivi ; au-delà de 99 : « 99+ ».
- Libellé lecteur d'écran : « {nom}, {n} rappels non lus » (« 1 rappel non lu », « aucun rappel non lu »).

Sélection et ordre (défaut, discrétion) : **3 lignes au maximum**, triées par non-lus décroissants ; à égalité, marques avant catégories, puis ordre d'ajout. « Voir tout » (bouton tertiaire centré sous les lignes) est affiché dès qu'il y a un suivi.

« Voir tout » : bascule sur l'onglet **Alertes**, sous-onglet **Fil** (pas de page empilée).

États :

| Situation | Rendu |
|-----------|-------|
| Abonnements en cours de lecture | Squelette de carte (3 lignes), jamais l'invitation en attendant |
| Aucun suivi (D-10) | Carte d'invitation : titre « Suivez vos marques » (`titleSmall`), texte, `AppButton` principal « Choisir mes marques » vers l'onglet Alertes, sous-onglet Abonnements |
| Compteurs en chargement | Noms affichés, pastille remplacée par un indicateur 16 x 16 |
| Compteurs indisponibles (erreur) | Noms affichés, « — » à la place de la pastille, mention sous la carte. **Ne jamais afficher 0 pour un compte inconnu** |
| Données locales (hors ligne) | Compteurs calculés en local + mention des 30 jours sous la carte ; un 0 hors ligne ne vaut pas absence de rappel |

Exactitude des compteurs (obligatoire) :
- Le compteur d'une ligne est égal au nombre de cartes « NON LU » de la liste qu'elle ouvre (même source, même filtre).
- `fetchSubscribedRappels` plafonne à 100 rappels **tous suivis confondus** : une grosse catégorie peut évincer ceux d'une marque et produire un faux 0. Interroger chaque suivi séparément (même fonction avec un seul élément) et réutiliser ce résultat pour la liste. Ces requêtes ne doivent pas piloter le bandeau du Fil (`filFromLocalProvider`).
- Les compteurs se mettent à jour au retour d'une fiche ou d'une liste, au retour sur l'onglet Accueil (lecture faite depuis Favoris ou le Fil), après ajout ou retrait d'un suivi, et après synchronisation ou tirer-pour-actualiser.

### 3. Liste d'un seul suivi (D-11)

Page empilée : `AppBar` avec le nom du suivi, liste verticale de `RappelCard` (existante, avec statut lu / non lu), ouverture de `RappelDetailsPage`, tirer-pour-actualiser. Chargement : `RappelCardShimmer`. Hors ligne : `SyncStatusBanner`, `OfflineLimitNotice`, `OfflineEmptyState` si vide. Aucun filtre ni tri nouveau.

### 4. Dernières alertes (HOME-02 ; D-12, D-13)

`SectionHeader('Dernières alertes', trailing: « Rafraîchir »)`. **5 cartes** (défaut : conserve `limit: 5` et le calcul du badge d'onglet), empilées, écart 8.

Carte (`AppCard`, padding 12, toute la carte cliquable) :

| Zone | Contenu |
|------|---------|
| Gauche | Vignette 80 x 80, rayon 8, `BoxFit.cover`, `OfflineImage` avec l'URL brute |
| Droite, ligne 1 | Titre, `titleSmall`, 2 lignes max, ellipse |
| Droite, ligne 2 | Marque, `bodySmall`, `onSurfaceVariant`, 1 ligne ; omise si vide |
| Droite, ligne 3 | Date `dd/MM/yyyy`, `bodySmall`, puis `AppBadge('NOUVEAU')` si publiée depuis 7 jours au plus |

- Sans image ou en erreur : fond `surfaceContainerHighest` et icône `image_not_supported_outlined` seule (libellé sémantique « Image indisponible »).
- Hauteur libre : la carte grandit avec le texte, aucune hauteur fixe.
- Pas de badge de risque ni de « NON LU » (D-12 limite le contenu).
- Chargement : 5 squelettes de même géométrie. Conserver le nom de classe `_AlertCardShimmer` (utilisé par les tests).
- Sous la liste : `AppButton` secondaire pleine largeur « Voir tous les rappels » (conservé).
- `newAlertsNotifier` reste alimenté avec le nombre de non-lus parmi ces 5 rappels.

### 5. Catégories (D-05)

`SectionHeader('Catégories', trailing: bouton tertiaire « Toutes les catégories »)` vers `CategoriesScreen`.
Rangée horizontale défilante, 5 entrées existantes : Alimentation, Bébé, Automobile, High-tech, Maison. Tuile 48 x 48 (rayon 12, fond `primary` à 10 %, icône 24), libellé `bodySmall` dessous. Largeur minimale 72, écart 8, toute l'entrée cliquable (`InkWell`), hauteur non figée.

### 6. Notifications (D-07)

**Accueil** : `AppCard` avec icône, titre, texte et `AppButton` principal « Activer les notifications » (état de chargement « Activation... »). Après succès, la carte disparaît et un message confirme. Après refus, la carte reste et un message explique.

**Onglet Alertes, sous-onglet Abonnements** (à livrer avant ou avec le retrait du bouton « Désactiver ») : en tête de liste, `SwitchListTile` « Notifications des rappels » dans une `AppCard`. Interrupteur désactivé pendant la bascule ; il reflète le résultat réel. Désactivation immédiate, sans confirmation (réversible).

L'état est partagé : une bascule dans Alertes fait réapparaître ou disparaître la carte de l'accueil sans redémarrage (les onglets restent montés dans l'`IndexedStack`).

### 7. Retour en haut

Conservé : mini bouton flottant au-delà de 300 px, infobulle « Revenir en haut ».

---

## États de la page et interactions

| Cas | Comportement |
|-----|--------------|
| Ouverture | Base locale d'abord, API si la base est vide (inchangé) |
| Tirer-pour-actualiser et « Rafraîchir » | Synchronisation forcée, puis rechargement des dernières alertes et des suivis |
| Échec des dernières alertes | Message d'erreur dans le bloc 4 seulement ; recherche, scan, suivis et catégories restent utilisables |
| Premier lancement hors ligne | Écran de garde de `MainScreen` inchangé |

Chaque bloc se charge indépendamment : les suivis ne retardent jamais les dernières alertes.

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | « Choisir mes marques » (invitation sans suivi) |
| Slogan | « Vos achats surveillés, votre famille protégée » |
| Texte indicatif de recherche | « Rechercher un produit, une marque... » |
| Infobulle du scan | « Scanner un code-barres » |
| Titres de section | « Mes alertes suivies », « Dernières alertes », « Catégories » |
| Liens et boutons | « Voir tout », « Rafraîchir », « Voir tous les rappels », « Toutes les catégories » |
| Invitation, titre | « Suivez vos marques » |
| Invitation, texte | « Retrouvez ici les rappels des marques et catégories qui vous concernent. » |
| Empty state heading | « Aucune alerte disponible. » |
| Empty state body | « Tirez vers le bas pour actualiser. » |
| Error state | « Impossible de charger les alertes. » (texte exact conservé) puis, dans un second `Text`, « Vérifiez votre connexion, puis réessayez. » |
| Compteurs indisponibles | « Compteurs indisponibles. Tirez vers le bas pour réessayer. » |
| Compteurs hors ligne | « Hors ligne : résultats limités aux 30 derniers jours » (`kOfflineLimitText`) |
| Liste d'un suivi vide, titre | « Aucun rappel trouvé pour ce suivi » |
| Liste d'un suivi vide, texte | « Tirez vers le bas pour actualiser. » |
| Liste d'un suivi, erreur | « Impossible de charger les rappels. Vérifiez votre connexion, puis tirez vers le bas. » (jamais l'exception brute) |
| Notifications, titre | « Alertes instantanées » |
| Notifications, texte | « Activez les notifications pour être alerté des nouveaux rappels de produits. » |
| Notifications activées | « Notifications activées. Réglage disponible dans l'onglet Alertes. » |
| Notifications refusées ou échec | « Notifications non activées. Vérifiez les réglages de votre appareil. » |
| Échec de la désactivation | « Notifications non désactivées. Réessayez. » |
| Interrupteur (Alertes) | « Notifications des rappels » / « Être alerté des nouveaux rappels » |
| Destructive confirmation | Aucune action destructive dans cette phase |

Tous les libellés de l'accueil sont correctement accentués (les « Dernieres », « categories », « Bebe » actuels sont corrigés).

---

## Points d'attention pour le plan (tests et intégration)

- `test/home_offline_test.dart` : le test du bandeau « 2 nouvelles alertes » devient sans objet (D-13) ; le test de tirer-pour-actualiser cherche un `SingleChildScrollView`, à remplacer par `CustomScrollView`.
- `test/home_screen_states_test.dart` : l'état d'erreur est provoqué par une valeur invalide de `last_seen_alert_date`. Si ce suivi de dernière visite (utilisé seulement par le bandeau) est supprimé, provoquer l'erreur autrement.
- Les tests montent `HomeScreen` seul, avec un `MaterialApp` sans `AppTheme` : la bascule d'onglet et les nouveaux providers doivent le supporter.
- La bascule vers un onglet et un sous-onglet depuis l'accueil n'existe pas encore : un petit mécanisme partagé est nécessaire (comme `newAlertsNotifier`).
- `SectionHeader` : l'action de droite n'est pas flexible. « Catégories » + « Toutes les catégories » risque de déborder à 200 % de taille de texte ou à 320 px de large (estimation à la lecture du code, non mesurée) : prévoir un repli (action sous le titre) et un test.
- Le compteur de non-lus s'affiche en 11 px via `AppBadge` : vérifier sa lisibilité.
- Contraintes de fin de phase : tests verts et `flutter analyze` à 0 issue.

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| shadcn official | aucun (projet Flutter) | not applicable |
| tiers | aucun ; aucune nouvelle dépendance | not applicable |

---

## Checker Sign-Off

- [x] Dimension 1 Copywriting: FLAG (non bloquant)
- [x] Dimension 2 Visuals: PASS
- [x] Dimension 3 Color: PASS
- [x] Dimension 4 Typography: FLAG (non bloquant)
- [x] Dimension 5 Spacing: FLAG (non bloquant)
- [x] Dimension 6 Registry Safety: PASS

**Approval:** approved 2026-12-07
