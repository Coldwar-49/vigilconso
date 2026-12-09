---
phase: 9
slug: refonte-des-crans
status: approved
reviewed_at: 2026-12-07
shadcn_initialized: false
preset: none
created: 2026-12-07
---

# Phase 9 — UI Design Contract

> Contrat visuel et d'interaction de la refonte des écrans (SCRN-01 à SCRN-04). Présentation uniquement : aucune nouvelle fonctionnalité métier, aucune nouvelle dépendance.
> Sources : « D-xx » = `09-CONTEXT.md` ; « P7 » = `lib/design/` ; « P8 » = `08-UI-SPEC.md` ; « (défaut) » = choix du chercheur, non validé par l'utilisateur.

**Règle générale :** toute information ou action actuellement affichée et non mentionnée dans ce contrat est conservée.

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none (Flutter : shadcn sans objet) |
| Preset | not applicable |
| Component library | Material 3 + `lib/design/design.dart` (`AppCard`, `AppButton`, `AppChip`, `AppBadge`, `RiskBadge`, `SectionHeader`) |
| Icon library | Material Icons |
| Font | Inter embarquée (P7) |

Garde `test/design/no_hardcoded_style_test.dart` : aucun style en dur dans `lib/screens` et `lib/widgets`.

Ajouts autorisés (défaut) :

| Ajout | Contrat |
|-------|---------|
| `lib/widgets/state_message.dart` | État vide ou erreur : icône 48 dans un cercle (padding 24), titre `titleMedium`, texte `bodyMedium`, action facultative. Centré et **défilable par lui-même** (`AlwaysScrollableScrollPhysics`), comme `OfflineEmptyState` : on le passe directement à `PullToRefresh` |
| `AppButtonVariant.destructive` | Bouton plein `error` / `onError`, défini dans `lib/design/` |

---

## Spacing Scale

Tokens `AppSpacing` inchangés (P7, P8).

| Token | Value | Usage dans cette phase |
|-------|-------|------------------------|
| xs | 4px | Entre lignes d'une carte, libellé / valeur du détail |
| sm | 8px | Entre cartes d'une liste, entre puces et badges |
| md | 12px | Padding des cartes de rappel, vignette / texte |
| lg | 16px | Marge de page, padding et écart des cartes de section |
| xl | 24px | Entre groupes (panneau de filtres, formulaire) |
| xxl | 32px | Padding des états vide et erreur, marges de l'onboarding |
| xxxl | 48px | Cibles tactiles minimales |

Rayons : cartes `lg` (thème), vignette `sm`, image du détail `md`, puces `pill`.
Exceptions : vignette 80 x 80 (`kLatestAlertThumbSize`) ; `xxs` seulement dans les badges existants.
Listes : marge horizontale 16, écart 8, `margin: EdgeInsets.zero` sur les cartes (P8).
Sur écran large : contenu centré, largeur maximale 640 (défaut) ; À propos et Contact gardent 600.

---

## Typography

Quatre tailles (12, 14, 16, 22) et deux graisses (400, 600), plus les exceptions héritées.

| Role | Style du thème | Size | Weight | Line Height | Usage |
|------|----------------|------|--------|-------------|-------|
| Body | `bodyLarge` | 16px | 400 | 1.5 | Valeurs et consignes du détail, résultat de scan, pages de texte |
| Body secondaire | `bodyMedium` | 14px | 400 | 1.43 | États, descriptions |
| Label | `bodySmall` | 12px | 400 | 1.33 | Marque, date, catégorie, libellés du détail |
| Titre de carte | `titleSmall` | 14px | 600 | 1.43 | Titre d'une carte de rappel |
| Titre de bloc | `titleMedium` | 16px | 600 | 1.5 | `SectionHeader(compact: true)`, titres d'état |
| Heading | `titleLarge` | 22px | 700 (hérité) | 1.27 | `AppBar`, titre du détail, titres de page et d'onboarding |

- Remplacer `headlineSmall` (24 px, À propos, Contact, onboarding) par `titleLarge` (défaut).
- Supprimer les `copyWith(fontWeight / height / fontStyle)` des écrans touchés.
- Exceptions héritées, inchangées : `AppBadge` 11px / 800, `RiskBadge` `labelSmall` 11px, puces `labelMedium` 12px / 600, boutons `labelLarge`.

---

## Color

| Role | Value (clair / sombre) | Usage |
|------|------------------------|-------|
| Dominant (60%) | `#F6F8FC` / `#0B1426` | Fond de page, `AppBar` |
| Secondary (30%) | `#FFFFFF` / `#121E36` | Cartes, feuille de filtres, barres basses |
| Accent (10%) | `#0B3D91` / `#8FB4FF` (`primary`) | Liste ci-dessous |
| Destructive | `#B3261E` / `#FFB4AB` (`error`) | Erreurs et actions destructives (« Vider les favoris », « Confirmer ? » de l'historique) |

Accent réservé à : bouton principal de l'écran, barre d'accent de `SectionHeader`, puce sélectionnée (`primaryContainer`), badges « NON LU » et « NOUVEAU », cœur de favori actif, point « filtres actifs », indicateur de page, icône de scan au repos, icônes de contact, fond du bloc « Consignes de sécurité » (`primaryContainer`).

Règles :
- D-04 : le rouge est réservé au risque grave, aux erreurs et aux actions destructives. Le détail ne colore plus en rouge ses titres, icônes et fonds de « Risque » et « Consignes » ; seul `RiskBadge` porte la couleur du niveau.
- `AppBar` des favoris : supprimer le fond `primary` et le texte `Colors.white`, utiliser le thème.
- Les couleurs `AppColors.accent(i)` des catégories et de l'onboarding sont conservées.

---

## Composant partagé : carte de rappel (D-01)

Une seule géométrie pour `RappelCard` et `LatestAlertCard` (mise en page commune ; les deux noms de classe restent).

`[vignette 80 x 80] 12 [colonne de texte] [action facultative 48 x 48]`

| Ligne | Contenu | Présence |
|-------|---------|----------|
| 1 | Badges « NON LU », « NOUVEAU » (7 jours au plus), catégorie `bodySmall` `onSurfaceVariant` ; `Wrap` | Listes ; accueil : inchangé (P8) |
| 2 | Titre `titleSmall`, 2 lignes max | Toujours |
| 3 | Marque `bodySmall`, 1 ligne | Si renseignée |
| 4 | Date `dd/MM/yyyy` `bodySmall` (défaut : remplace « il y a X j ») | Si lisible |
| 5 | `RiskBadge` (texte réel du rappel) | Listes, si renseigné ; absent de l'accueil |

- Vignette à gauche (elle quitte la droite) ; sans image : fond `surfaceContainerHighest` et `image_not_supported_outlined` seul, libellé « Image indisponible ».
- Toute la carte est cliquable ; hauteur libre.
- Libellé sémantique conservé : titre, marque, date, puis « non lu » quand le rappel n'est pas lu.
- « NON LU » : listes de catégorie, recherche, Fil, liste d'un suivi. Absent des favoris.
- `RappelCardShimmer` : même géométrie, nom conservé ; l'effet s'applique au contenu et non à la carte entière (défaut). La recherche l'utilise à la place de son squelette propre.

---

## SCRN-01 — Listes, recherche, filtres (D-02)

Comportement des filtres, tris et recherche inchangé.

### Liste par catégorie (`rappel_screen.dart`)
Point focal : la liste de cartes. Ordre : recherche, bandeaux (synchronisation, limite hors ligne), compteur et tri, cartes, pagination.
- Recherche : texte « Produit ou marque... » ; le bouton « OK » devient un `IconButton` `arrow_forward`, infobulle « Rechercher » (défaut) ; « Effacer » en infobulle sur la croix.
- Compteur (« 1 résultat » / « {n} résultats ») et puces « Récent » / « Ancien » dans un `Wrap` : aucun débordement à 360 dp et 200 %.
- Pagination : infobulles « Page précédente » / « Page suivante ».
- Bouton flottant « Actualiser » conservé.
- Erreur : `StateMessage` + « Réessayer », jamais `e.toString()`. Vide : `StateMessage` + « Rafraîchir ». Les deux restent compatibles avec le tirer-pour-actualiser.
- Apparition en cascade conservée (révision en phase 10).

### Recherche (`search_screen.dart`)
Point focal : le champ, puis les résultats.
- Texte indicatif « Produit ou marque... » (D-07).
- Point « filtres actifs » : `Badge` sans libellé en `primary` sur l'icône `tune`.
- Compteur et tri : même `Wrap` que la liste. Le compteur reste « {n} / {total} résultats » quand les filtres masquent des résultats, sinon « 1 résultat » / « {n} résultats ». Puces actives : `AppChip` supprimables, rangée défilante.
- Suggestions de saisie (autocomplétion) conservées, avec leur barre de progression.
- Historique : titre en `SectionHeader(compact: true)` « Recherches récentes » ; entrées conservées (toucher : relance la recherche) avec leur bouton « Copier dans la recherche ». « Effacer l'historique » conservé ; pendant la confirmation, « Confirmer ? » (`error`) et « Annuler ». Actions en `AppButton` tertiaire.
- États aucune recherche, aucun résultat, erreur : `StateMessage`. L'erreur garde son bouton « Réessayer ». Hors ligne : `OfflineEmptyState` inchangé.

### Filtres (`filter_panel.dart`)
Point focal : le bouton « Appliquer les filtres ».
Titre « Filtres » (`titleLarge`) ; groupes « Niveau de risque », « Période », « Marque / mot-clé », « Statut » en `SectionHeader(compact: true)`, écart 24 ; puces `AppChip` ; « Réinitialiser » en `AppButton` tertiaire, « Appliquer les filtres » principal. `Wrap` avec `runSpacing` 8.

### Catégories (`categories_screen.dart`)
Point focal : la liste des cartes de catégorie.
Cartes conservées (tuile d'icône colorée, nom `titleMedium`, description 2 lignes, chevron). Titre « Sélectionnez une catégorie » en `SectionHeader`. Chevron et icône décoratifs exclus de la sémantique.

---

## SCRN-02 — Détail d'un rappel (D-03, D-04)

Point focal : le titre et le badge de risque.

`AppBar` : titre fixe « Détail du rappel » (défaut ; le libellé complet est dans le corps) ; actions favori, « Suivre cette marque », menu. Le partage n'est plus en double : un seul, dans la barre basse (défaut).

| # | Bloc | Contenu |
|---|------|---------|
| 1 | Images | Carrousel et plein écran conservés ; fermeture en `IconButton` 48 dp « Fermer », sous la barre d'état |
| 2 | Titre | Libellé `titleLarge` sans troncature, Marque, Référence |
| 3 | « Risque identifié » | `RiskBadge` par risque, Motif du rappel, description complémentaire. Carte neutre |
| 4 | « Consignes de sécurité » | Liste des conduites à tenir, `bodyLarge`, carte `primaryContainer` |
| 5 | « Informations produit » | Catégorie, Sous-catégorie, DDM, Conditionnement, Conservation |
| 6 | « Lots concernés » | Inchangé, masqué si vide (sans double espace) |
| 7 | « Dates clés » | Publié, Début et Fin de commercialisation, Fin de rappel |
| 8 | « Distributeurs » | Distributeur |
| 9 | « Informations complémentaires » | Contact, Compensation |
| 10 | Barre d'actions fixe | « Fiche officielle » (principal), « Affichette PDF » si disponible, « Partager » (texte de `_shareRappel`) ; mention hors ligne conservée |

- Aucune information supprimée. La ligne « Date commercialisation » du bloc produit n'est plus répétée : même champ que « Début de commercialisation » (défaut).
- La ligne « Conditionnement » lit la clé `conditionements` (un seul « n »), alors que le modèle et « Lots concernés » lisent `conditionnements`. L'afficher seulement si elle a une valeur (défaut) ; ne pas changer la clé sans vérifier l'API.
- Rangées d'information : libellé `bodySmall` « {libellé} : » **au-dessus** de la valeur `bodyLarge` sélectionnable (défaut ; remplace la colonne fixe de 140 px).
- Un seul `FilledButton` sur la page (un test en dépend).

---

## SCRN-03 — Alertes, abonnements, favoris (D-05)

### Fil (`mes_alertes_screen.dart`)
Point focal : les cartes non lues (badge « NON LU »).
Cartes partagées. Vide : `StateMessage`. Erreur : `StateMessage`, jamais `'Erreur : $e'`. Hors ligne vide : passer `OfflineEmptyState` directement à `PullToRefresh` (même défaut que D-07, à tester par le geste).

### Abonnements (`alertes_screen.dart`)
Point focal : les suivis. Interrupteur de notifications inchangé en tête. Puis deux `AppCard` :
- « Marques suivies » (`SectionHeader(compact: true)`, action « Ajouter une marque ») : une ligne par marque, `Divider`, `delete_outline` « Ne plus suivre ». Vide : « Aucune marque suivie. ».
- « Catégories suivies » : puces `AppChip` en `Wrap`.
Erreur : « Impossible de lire vos abonnements. » + `AppButton` secondaire « Réessayer » (défaut : relit `subscriptionProvider`). Dialogue d'ajout inchangé.

### Favoris (`favorites_screen.dart`)
Point focal : la liste des cartes enregistrées.
- La grille à deux colonnes devient une liste de cartes partagées (D-01), avec cœur plein à droite, 48 x 48, infobulle « Retirer des favoris ».
- Titre « Mes favoris ({n}) » ; « Tout supprimer » conservé.
- Chargement : `RappelCardShimmer`. Vide : `StateMessage`. Erreur : `StateMessage` + « Réessayer » ; ne plus afficher « Aucun favori » quand la lecture échoue.

### Liste d'un suivi
Voir correctif D-07-1 ; états en `StateMessage` avec les textes P8 inchangés.

---

## SCRN-04 — Scanner, À propos, contact, onboarding (D-06)

Parcours, permissions et champs inchangés.

### Scanner (`barcode_scanner.dart`, `scan_result_view.dart`)
Point focal : le bouton « Scanner un produit » avant le scan, le résultat après.
- Message d'attente et progression dans une `AppCard` ; « Vérifier à nouveau » secondaire.
- Écran caméra : ajout d'une légende en bas, sur fond `surface` : « Placez le code-barres devant la caméra » (défaut).
- Résultat : bloc teinté et bordé selon `ScanOutcome` (couleurs actuelles) ; titre `titleMedium`.
- Rappel trouvé : « Code-barres : {gtin} » conservé sous l'en-tête du résultat ; une `AppCard` par rappel (produit `titleSmall`, puis « Marque », « Raison », « Date », lien sélectionnable), texte en `onSurface` ; seuls l'en-tête, l'icône et la bordure restent rouges. Les « --- Rappel n --- » disparaissent. Pas de navigation nouvelle.
- Textes testés conservés à l'identique : « ATTENTION: Produit rappelé! » (sans l'emoji), « (données hors ligne) », « {n} autres rappels », « Vérification incomplète hors ligne » et la phrase complète du cas « aucun rappel » (emoji compris : un test l'exige).

### À propos (`about_screen.dart`)
Point focal : le logo et le nom de l'application.
Logo, nom, version, puis trois `AppCard` avec `SectionHeader(compact: true)` : « À propos de l'application », « Contact », « Mentions légales ». Texte descriptif et version inchangés (POLISH-02, phase 10).

### Contact (`contact_screen.dart`)
Point focal : le formulaire et son bouton « Envoyer le message ».
Titre, texte, carte « Informations de contact », carte « Formulaire de contact ». Champs : bordure du thème (supprimer le rayon local). Message d'état placé au-dessus du bouton, sans double écart quand il est absent. Bouton pleine largeur avec état de chargement.

### Onboarding (`onboarding_screen.dart`)
Point focal : l'icône et le titre de la page. « Passer » en `AppButton` tertiaire ; contenu de page défilable (aucun débordement à 200 %) ; indicateurs et « Suivant » / « Commencer » inchangés.

---

## Correctifs reportés de la phase 8 (D-07)

| # | Correctif | Critère de réussite |
|---|-----------|---------------------|
| 1 | `follow_rappels_screen.dart` : `OfflineEmptyState` donné directement à `PullToRefresh` | Test faisant le geste : 1 appel |
| 2 | `SectionHeader` : repli selon la place nécessaire (`Wrap` avec `spaceBetween`), sans les seuils 320 px / 1,3 | « Catégories » entier sur une ligne à 360 dp, 115 % et 130 % |
| 3 | « Rafraîchir » : état `_refreshing`, `AppButton(loading:)` | Bouton bloqué et indicateur visible pendant l'actualisation |
| 4 | `home_header_delegate.dart` : titre découpé (`ClipRect`) à partir de `topPadding` ; structure de l'arbre indépendante du défilement | Rien ne passe sous la barre d'état |
| 5 | Texte indicatif de recherche : « Produit ou marque... » (modifie P8) | Non tronqué à 360 dp, 100 % |

Les autres avertissements de `08-UI-REVIEW.md` ne sont pas repris ici.

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | « Fiche officielle » (détail d'un rappel) |
| Autres actions principales | « Appliquer les filtres », « Scanner un produit », « Envoyer le message », « Commencer » |
| Empty state, catégorie | « Aucun rappel trouvé » / « Aucun rappel dans la catégorie « {nom} ». Actualisez pour vérifier. » |
| Empty state, recherche | « Aucun résultat » / « Aucun rappel ne correspond à votre recherche. Essayez d'autres mots-clés ou supprimez des filtres. » |
| Empty state, historique | « Aucune recherche récente » / « Vos recherches apparaîtront ici. » |
| Empty state, Fil | « Aucun rappel pour vos abonnements » / « Ajoutez des marques ou catégories depuis l'onglet Abonnements. » |
| Empty state, favoris | « Aucun favori pour le moment » / « Ajoutez des rappels depuis leur page détail. » |
| Error state, listes et Fil | « Impossible de charger les rappels » / « Vérifiez votre connexion, puis réessayez. » |
| Error state, recherche | Titre : « Impossible de charger les résultats. » ; texte : « Vérifiez votre connexion et réessayez. » ; action : « Réessayer » |
| Error state, favoris | « Impossible de lire vos favoris » / « Réessayez. » |
| Destructive confirmation | Vider les favoris : « Supprimer tous vos favoris ? Cette action est définitive. », boutons « Annuler » et « Supprimer » (`destructive`) |
| Autres suppressions | Un favori, une marque : immédiat avec message ; historique : « Confirmer ? » pendant 3 s (inchangé) |

Textes affichés par les écrans touchés : correctement accentués. Aucune exception brute (D-05). Hors ligne : ne jamais affirmer qu'aucun rappel n'existe.

---

## Points d'attention pour le plan

- Chaînes, icônes et types attendus par les tests à conserver : « Dates clés », « Publié : », « Lots concernés », « Liens disponibles avec une connexion », « Actualiser », « Réessayer », « 7 jours », icône `tune`, `delete_outline`, `RappelCardShimmer`, libellés « NON LU » et catégorie sur les cartes.
- `SectionHeader` sans action : une seule `Row`, sans `LayoutBuilder` (testé).
- Les tests montent des écrans sans `AppTheme` : les nouveaux composants doivent le supporter.
- `RiskLevel.fromText` classe en « non précisé » un risque comme « Listeria » : badge neutre, comportement inchangé.
- Fin de phase : tests verts (642 au départ) et `flutter analyze` à 0 issue.

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| shadcn official | aucun (projet Flutter) | not applicable |
| tiers | aucun ; aucune nouvelle dépendance | not applicable |

---

## Checker Sign-Off

- [ ] Dimension 1 Copywriting: PASS
- [ ] Dimension 2 Visuals: PASS
- [ ] Dimension 3 Color: PASS
- [ ] Dimension 4 Typography: PASS
- [ ] Dimension 5 Spacing: PASS
- [ ] Dimension 6 Registry Safety: PASS

**Approval:** approved 2026-12-07 (sur instruction du coordinateur, après correction des 2 blocages ; cases ci-dessus non renseignées par le chercheur)
