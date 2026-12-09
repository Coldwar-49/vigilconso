---
phase: 10
slug: finitions-et-accessibilit
status: draft
shadcn_initialized: false
preset: none
created: 2026-12-08
---

# Phase 10 — Contrat UI : finitions et accessibilité

> POLISH-01 à POLISH-04. Présentation uniquement : aucune nouvelle fonctionnalité, aucune nouvelle dépendance.
> Sources : « D-xx » = `10-CONTEXT.md` ; « P9 » = `09-UI-SPEC.md` ; « (défaut) » = choix du chercheur, non validé par l'utilisateur.
> Constats établis par lecture du code, sans exécution (aucune commande Flutter lancée).

**Règle générale :** tout ce qui n'est pas cité ici reste comme en P9. Les tests qui attendent un texte modifié par ce contrat sont mis à jour avec lui.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none (Flutter : shadcn sans objet) |
| Preset | not applicable |
| Component library | Material 3 + `lib/design/design.dart`, `lib/widgets/state_message.dart` |
| Icon library | Material Icons |
| Font | Inter embarquée |

Gardes conservées : `test/design/no_hardcoded_style_test.dart`, `flutter analyze` à 0 issue.

## Spacing Scale

Tokens `AppSpacing` inchangés.

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4px | Écarts internes |
| sm | 8px | Entre cartes, puces, boutons empilés |
| md | 12px | Padding des cartes de rappel |
| lg | 16px | Marge de page |
| xl | 24px | Entre groupes |
| xxl | 32px | Padding des états |
| xxxl | 48px | Cible tactile minimale |

Exceptions héritées : `xxs` (2px) dans les badges et rangées d'information ; vignette 80 x 80.

## Typography

Échelle P9 inchangée, aucun style nouveau.

| Role | Style | Size | Weight | Line Height |
|------|-------|------|--------|-------------|
| Label | `bodySmall` | 12px | 400 | 1.33 |
| Body | `bodyMedium` | 14px | 400 | 1.43 |
| Body large / titre de bloc | `bodyLarge` / `titleMedium` | 16px | 400 / 600 | 1.5 |
| Heading | `titleLarge` | 22px | 700 (hérité) | 1.27 |

Exceptions héritées : badges et `labelSmall` 11px. Supprimer le `copyWith(fontWeight: w700)` de `lib/widgets/first_launch_offline_view.dart`.

## Color

| Role | Clair / sombre | Usage |
|------|----------------|-------|
| Dominant (60%) | `#F6F8FC` / `#0B1426` | Fond de page, `AppBar` |
| Secondary (30%) | `#FFFFFF` / `#121E36` | Cartes, feuilles, barres |
| Accent (10%) | `#0B3D91` / `#8FB4FF` | Réservé à la liste P9 (bouton principal, en-têtes, puce sélectionnée, badges, favori actif, indicateurs) |
| Destructive | `#B3261E` / `#FFB4AB` | Erreurs et actions destructives |

---

## POLISH-01 — États

### Contrat commun

| État | Composant | Détail |
|------|-----------|--------|
| Chargement d'une liste | `RappelCardShimmer` | Y compris l'accueil |
| Chargement d'une action | `AppButton(loading:)` ou indicateur existant | Inchangé |
| Vide | `StateMessage` | Icône neutre |
| Erreur | `StateMessage(isError: true)` + « Réessayer » | Réseau : `wifi_off_rounded` ; lecture locale : `error_outline` |
| Hors ligne sans résultat | `OfflineEmptyState` | Ne jamais affirmer qu'aucun rappel n'existe |
| Information partielle (données anciennes, compteurs) | Ligne `bodySmall` en place | Les données restent affichées |

Titres d'état sans point final (défaut). Texte d'erreur réseau unique : « Vérifiez votre connexion, puis réessayez. »

### Écarts à corriger

| Fichier | Constat | Contrat |
|---------|---------|---------|
| `lib/screens/home_screen.dart` (`_buildLatestSection`) | Erreur et vide en `Text` bruts ; hors ligne, affiche « Aucune alerte disponible. » | `StateMessage(scrollable: false)`. Erreur : « Impossible de charger les alertes » + « Réessayer ». Vide en ligne : « Aucune alerte disponible » / « Tirez vers le bas pour actualiser. ». Vide hors ligne : `OfflineEmptyState` rendu non défilant (ajouter le paramètre) |
| `lib/screens/home_screen.dart` (`_AlertCardShimmer`), `lib/widgets/shimmer_loading.dart` (`HomeAlertShimmer`, inutilisé) | Squelettes en double | Utiliser `RappelCardShimmer`, supprimer les deux autres |
| `lib/widgets/home/follow_summary_section.dart` (`_SummarySkeleton`) | Squelette sans effet, contrairement aux autres | L'envelopper dans `ShimmerLoading` |
| `lib/widgets/first_launch_offline_view.dart` | Réécrit `StateMessage` ; non défilable, risque de débordement à 200 % | Reposer sur `StateMessage` (ajouter `actionLoading`), mêmes textes |
| `lib/screens/follow_rappels_screen.dart` | Erreur sans bouton, texte différent des autres listes | Titre « Impossible de charger les rappels », texte commun, « Réessayer » (appelle `refresh`) |
| `lib/screens/search_screen.dart` (`_buildErrorState`) | Icône, ponctuation et texte différents | Contrat commun ; titre « Impossible de charger les résultats » |
| `lib/screens/alertes_screen.dart` | Point final dans le titre d'erreur | « Impossible de lire vos abonnements » |
| `lib/screens/barcode_scanner.dart` | Permission refusée et échec du scan dans la carte d'attente neutre | `StateMessage(scrollable: false, isError: true)` ; titres « Caméra non autorisée » / « Scan impossible », textes actuels en message. « Scanner un produit » reste le seul bouton. Attente et « Scan annulé » : carte inchangée |
| `lib/screens/barcode_scanner.dart` (`MobileScanner`) | Pas d'`errorBuilder` : l'échec de la caméra n'utilise pas nos états | `StateMessage` « Caméra indisponible » / « Revenez en arrière, puis réessayez. » |
| `lib/screens/search_screen.dart` (`_applyFiltersAndSearch`) | `_showingHistory` non remis à faux : l'historique peut masquer les résultats (`deferred-items.md`, non reproduit) | Le remettre à faux ; test d'abord (défaut : hors D-08) |

Aucune exception brute affichée n'a été trouvée : garder ce comportement.

---

## POLISH-02 — Libellés et informations

### À propos (`lib/screens/about_screen.dart`, D-01 à D-03)

- « Version 2.1.0 » ; `pubspec.yaml` : `version: 2.1.0+3`. Constante unique et test comparant la constante à `pubspec.yaml` (pas de `package_info_plus`).
- Description : « VigilConso vous informe des rappels de produits en France. Recherchez un produit, scannez son code-barres et suivez des marques ou des catégories pour être alerté. Données publiques RappelConso ; application non officielle. »
- Contact : « E-mail : vigilconso@gmail.com » ; ligne « Site web » supprimée.
- Mentions : « Développé par VigilConso Team » devient « Développé par l'équipe VigilConso » (défaut).
- Aucune version sur l'accueil (D-07).

### Autres écarts

| Fichier | Actuel | Contrat |
|---------|--------|---------|
| `lib/widgets/scan_result_view.dart` | « 1 autres rappels trouvés. » (D-08) | « 1 autre rappel trouvé. » / « {n} autres rappels trouvés. » |
| idem | « ATTENTION: Produit rappelé! » | « ATTENTION : produit rappelé ! » (défaut) |
| idem | « ✅ Aucun rappel trouvé … (code-barres: x) » : emoji lu à voix haute en plus de l'icône | « Aucun rappel trouvé pour ce produit (code-barres : {gtin}) » (défaut ; remplace l'exigence P9) |
| idem ; `lib/screens/rappel_details_page.dart` (`_buildDatesSection`) | Dates affichées telles que reçues | `dd/MM/yyyy` comme les cartes ; valeur brute si illisible (défaut) |
| `lib/widgets/rappel_card.dart`, `rappel_details_page.dart` | Catégorie brute de l'API (minuscules, « equipements » sans accent) | Libellé de `AppConstants.categories` via l'inverse de `categoryApiValues` ; sinon valeur reçue avec majuscule initiale (défaut) |
| `lib/widgets/home/categories_row.dart` | Titre de la page ouverte différent selon l'entrée (« High-tech » / « Équipements de communication ») | Garder le libellé court sur la tuile, passer `AppConstants.categories[key]` comme `categoryTitle` |
| `lib/screens/contact_screen.dart` | « Adresse email », « adresse email valide » | « e-mail » |
| `lib/screens/alertes_screen.dart` | « Ex: Nestlé, Samsung... » | « Ex : Nestlé, Samsung… » |
| `rappel_details_page.dart` (plein écran) | « Image non disponible » | « Image indisponible » |
| `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist` | Nom « vigilconso » / « Vigilconso » | « VigilConso » (libellé affiché seulement, identifiants inchangés) |

### Textes Material en anglais (`lib/main.dart`)

Aucun `localizationsDelegates` : sélecteur de période, « Back », « Show menu », onglets et suppression de puce sont en anglais, y compris au lecteur d'écran.

Contrat (D-09, choix de l'utilisateur) : ajouter `flutter_localizations` (SDK Flutter) à `pubspec.yaml` et brancher `GlobalMaterialLocalizations.delegates` sur `MaterialApp`, avec `supportedLocales: [Locale('fr', 'FR')]`. Aucun délégué maison. Vérifier que la contrainte de version d'`intl` reste résoluble.

---

## POLISH-03 — Accessibilité (D-06)

### Contraste

Calcul sur les tokens : les couples de texte vérifiés atteignent 4,5:1 en clair et en sombre. Un écart non textuel :

| Fichier | Constat | Contrat |
|---------|---------|---------|
| `lib/screens/onboarding_screen.dart` | Points inactifs `outlineVariant` : 1,3:1 (clair), 1,7:1 (sombre) | `outline` (3,4:1 / 4,5:1) |

Ajouter à `test/design/contrast_test.dart` : `error` et `onSurfaceVariant` sur le fond de page (4,5), `outline` sur le fond de page (3,0).

### Cibles tactiles

| Fichier | Constat | Contrat |
|---------|---------|---------|
| `lib/widgets/sync_status_bar.dart` | « Réessayer » : `minimumSize` 24 et `shrinkWrap` | Hauteur 48, supprimer `shrinkWrap` |

Les autres cibles reposent sur les valeurs Material (48 dp sur mobile) : à confirmer par `meetsGuideline(androidTapTargetGuideline)` et `labeledTapTargetGuideline` sur chaque écran.

### Lecteur d'écran

| Fichier | Constat | Contrat |
|---------|---------|---------|
| `lib/screens/barcode_scanner.dart` | Bouton retour de la caméra sans libellé | `tooltip: 'Retour'` |
| `rappel_details_page.dart` (images) | Image cliquable sans libellé ni rôle | « Photo du produit {i} sur {n}, agrandir », rôle bouton ; points exclus. Plein écran : « Photo du produit » |
| `lib/widgets/rappel_card.dart` | Vignette réelle sans libellé | « Photo du produit » ; repli « Image indisponible » inchangé |
| idem + `lib/design/widgets/app_card.dart` | Libellé de carte ajouté aux textes enfants (lecture en double) ; « , , » si marque vide ; pas de rôle bouton | Un seul libellé : titre, marque, date, catégorie, risque, « nouveau », « non lu » (parties vides omises) ; textes visibles exclus ; l'action « Retirer des favoris » reste distincte ; `button: true` quand `onTap` |
| `lib/design/widgets/app_badge.dart` | « NON LU », « NOUVEAU » en capitales | `semanticsLabel` « Non lu », « Nouveau » ; texte visible inchangé |
| `lib/screens/main_screen.dart` | Badge lu comme un nombre seul | « 1 nouvelle alerte » / « {n} nouvelles alertes » |
| `lib/screens/search_screen.dart` | Point « filtres actifs » non annoncé | Infobulle « Filtres (actifs) » quand actifs, sinon « Filtres » |
| `onboarding_screen.dart` | Position non annoncée | « Page {i} sur 3 » sur le groupe de points |
| `state_message.dart` (erreurs), `scan_result_view.dart`, message d'état de `contact_screen.dart` | Changements non annoncés | `Semantics(liveRegion: true)` |
| `filter_panel.dart`, `contact_screen.dart`, `onboarding_screen.dart` | Titres de page sans rôle d'en-tête | `header: true` |

### Texte à 200 %, largeur 360 dp

| Fichier | Risque | Contrat |
|---------|--------|---------|
| `lib/widgets/filter_panel.dart` (actions) | « Réinitialiser » fixe écrase « Appliquer les filtres » | `OverflowBar` : côte à côte si la place suffit, sinon empilés, bouton principal en premier |
| `lib/design/app_theme.dart` / `contact_screen.dart` | Messages de validation sur une ligne, tronqués | `errorMaxLines: 3` dans `inputDecorationTheme` |
| `lib/design/widgets/risk_badge.dart` | 2 lignes maximum : risque tronqué, y compris sur la fiche | Aucune limite sur la fiche ; 2 lignes sur les cartes |
| `lib/widgets/rappel_card.dart` | Titre réduit à quelques mots | `maxLines` 4 quand l'échelle atteint 1,5 |
| `rappel_screen.dart`, `search_screen.dart` | Compteur, tri et puces fixes au-dessus de la liste réduisent la zone utile | Les faire défiler avec la liste |
| `rappel_screen.dart` (pagination) | Rangée rigide | Texte en `Flexible` |
| `follow_summary_section.dart` | Nom de suivi sur 1 ligne | 2 lignes |
| `sync_status_bar.dart` | Texte comprimé par le bouton | Bouton sous le texte si la place manque |
| `rappel_details_page.dart` (barre basse) | « Fiche officielle » à l'étroit | Vérifier par test ; si débordement, bouton principal pleine largeur au-dessus des icônes |

Exception acceptée (défaut) : titres d'`AppBar` et slogan d'accueil peuvent être abrégés par « … ».

Test : chaque écran, filtres et onboarding à 360 x 640, `textScaler` 2.0, sans exception de débordement.

---

## POLISH-04 — Animations (D-04)

### Règle de réduction

Un seul utilitaire dans `lib/design/` : vrai si `MediaQuery.disableAnimationsOf(context)` ou `accessibilityFeatures.reduceMotion` (iOS). Tous les mouvements ci-dessous le consultent.

| Élément | Normal | Réduit |
|---------|--------|--------|
| Fondu entre chargement, contenu, vide, erreur | 200 ms, `Curves.easeOut`, opacité seule | Instantané |
| Cœur de la fiche (`rappel_details_page.dart`) | Échelle 0,8 à 1 + fondu, 200 ms, au changement seulement | Instantané |
| Transitions de page (`app_theme.dart`) | Builders actuels | Aucun mouvement : délégué recevant `kAlwaysCompleteAnimation` (geste de retour conservé) |
| Squelettes (`shimmer_loading.dart`, boucle de 1400 ms) | Inchangé | Statique, contrôleur arrêté |
| Retour en haut (`home_screen.dart`, 500 ms) | 300 ms | `jumpTo` |
| Onboarding « Suivant » (400 ms) | 300 ms | `jumpToPage` |
| Points de page (onboarding, fiche) | 250 ms | `Duration.zero` |
| Onglets d'Alertes (`alertes_screen.dart`) | Défaut | `Duration.zero` |

Ne pas passer `Duration.zero` à un défilement animé : utiliser les méthodes `jump`.

### Fondu partagé

Un widget unique (`AnimatedSwitcher`), utilisé par : dernières alertes, résumé des suivis, liste par catégorie, recherche, Fil, liste d'un suivi, Abonnements, favoris, résultat de scan.
- Clé selon le type d'état seulement : une actualisation de données ne relance pas le fondu.
- Disposition alignée en haut ; compatible avec `PullToRefresh`.

### Suppression de la cascade

`rappel_screen.dart` et `search_screen.dart` : retirer `_staggerController` et le glissement par carte (600 ms), remplacés par le fondu partagé (défaut ; P9 renvoyait ce point à la phase 10). Adapter `test/rappel_list_freshness_test.dart`.

Conservés tels quels : indicateurs de progression, effets Material (encre, feuilles, dialogues, messages).

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | « Fiche officielle » (inchangé) ; aucun nouveau CTA |
| Empty state heading | Textes P9 ; accueil : « Aucune alerte disponible » |
| Empty state body | Textes P9 ; accueil : « Tirez vers le bas pour actualiser. » |
| Error state | « Impossible de charger les rappels » / « Vérifiez votre connexion, puis réessayez. » + « Réessayer » |
| Destructive confirmation | Inchangées : « Supprimer tous vos favoris ? Cette action est définitive. » ; historique « Confirmer ? » |

---

## Hors périmètre

- Suivis insensibles aux accents (`SubscriptionService.matchesSubscriptions`) : reporté par `10-CONTEXT.md`.
- Constatés, non traités : le retour système en image plein écran quitte probablement la fiche ; « © 2025 » dans les mentions ; catégorie brute dans le widget Android.

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| shadcn official | aucun (projet Flutter) | not applicable |
| tiers | aucun ; aucune nouvelle dépendance | not applicable |

## Checker Sign-Off

- [ ] Dimension 1 Copywriting: PASS
- [ ] Dimension 2 Visuals: PASS
- [ ] Dimension 3 Color: PASS
- [ ] Dimension 4 Typography: PASS
- [ ] Dimension 5 Spacing: PASS
- [ ] Dimension 6 Registry Safety: PASS

**Approval:** pending
