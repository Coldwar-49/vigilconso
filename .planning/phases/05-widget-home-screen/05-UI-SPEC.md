---
phase: 5
slug: widget-home-screen
status: approved
reviewed_at: 2026-12-06
shadcn_initialized: false
preset: none
created: 2026-12-06
---

# Phase 5 — UI Design Contract

> Contrat visuel et d'interaction du widget Android (AppWidget XML / RemoteViews). Généré par gsd-ui-researcher, vérifié par gsd-ui-checker.
> Unités : dp pour les espacements, sp pour les textes (le widget n'est pas rendu par Flutter).

---

## Design System

| Property | Value |
|----------|-------|
| Tool | none (Android natif ; shadcn non applicable, projet Flutter) |
| Preset | not applicable |
| Component library | none (RemoteViews : LinearLayout, TextView, ImageView) |
| Icon library | aucune librairie ; 1 icône vectorielle drawable XML (`ic_widget_alert.xml`, triangle d'alerte 16dp, teinte accent) — réutiliser l'icône de lancement de l'app si plus simple |
| Font | Roboto (police système Android, comme l'app Material 3). Aucune police embarquée. |

Source : D-05 (couleurs de l'app, clair/sombre auto, pas de Material You), thème app `ColorScheme.fromSeed(#CC1421)`.

---

## Spacing Scale

| Token | Value | Usage |
|-------|-------|-------|
| xs | 4dp | Écart entre catégorie et date, gap icône/texte |
| sm | 8dp | Écart entre titre et ligne méta |
| md | 16dp | Padding intérieur de la carte (4 côtés) |
| lg | 24dp | Non utilisé dans le layout (réservé) |

Exceptions : coins de la carte à 16dp (identique à `cardTheme` de l'app, rayon 16). Marge extérieure du widget : gérée par le launcher (pas de marge ajoutée). Zone tactile : toute la carte (>= 48dp de haut, minHeight 80dp).

Taille : une seule définition redimensionnable. `minWidth=180dp`, `minHeight=80dp`, `targetCellWidth=3`, `targetCellHeight=1`, `minResizeWidth=110dp`, `minResizeHeight=40dp`, `resizeMode=horizontal|vertical`. Le layout est unique ; à partir de 2 cellules de haut, le titre passe de 2 à 3 lignes maximum (via mêmes vues, pas de second layout).

---

## Typography

3 tailles, 2 graisses.

| Role | Size | Weight | Line Height |
|------|------|--------|-------------|
| Titre du rappel (Heading) | 16sp | 700 (bold, `textStyle=bold`) | 1.25 ; `maxLines=2`, `ellipsize=end` |
| Catégorie / date (Body) | 14sp | 400 (normal) | 1.4 ; `maxLines=1`, `ellipsize=end` |
| « données du … » / message d'état (Label) | 12sp | 400 (normal) | 1.3 ; `maxLines=1` (message d'état vide : `maxLines=2`) |

Display : non utilisé. Pas de `autoSizeText`. Les tailles sont en sp (respect de la taille de police système).

---

## Color

Couleurs définies dans `res/values/colors.xml` et `res/values-night/colors.xml` ; le layout référence uniquement `@color/widget_*` (aucune couleur en dur, aucun `?attr` dynamique). Valeurs dérivées du thème Material 3 de l'app (seed `#CC1421`).

| Role | Clair | Sombre | Usage |
|------|-------|--------|-------|
| Dominant (60%) — `widget_surface` | #FFF8F7 | #201A1A | Fond de la carte (drawable `shape` rayon 16dp) |
| Secondary (30%) — texte | #201A1A (titre) / #534342 (catégorie, date, « données du ») | #ECE0DF (titre) / #D8C2C0 (catégorie, date, « données du ») | Textes |
| Accent (10%) — `widget_accent` | #CC1421 | #FFB3AE | Voir liste réservée |
| Destructive | n/a | n/a | Aucune action destructrice dans cette phase |

Accent reserved for : (1) liseré vertical de 4dp à gauche de la carte, (2) icône d'alerte devant la catégorie, (3) texte de la catégorie. Jamais le titre, jamais le fond, jamais le texte « données du … ».

Contraste : titre et textes secondaires >= 4.5:1 sur la surface dans les deux thèmes. Le thème sombre suit le système automatiquement (`values-night`), sans réglage utilisateur.

---

## Layout et états

Structure (de haut en bas, `widget_root` cliquable, padding md 16dp, liseré accent 4dp à gauche) :

1. Ligne méta haute : icône 16dp + 4dp + catégorie (14sp, accent).
2. Titre (16sp bold, 2 lignes max), 8dp au-dessus.
3. Ligne basse : date de publication (14sp) ; 4dp plus bas, « données du 4 déc. à 14:30 » (12sp).

| État | Rendu |
|------|-------|
| Normal (rappel connu) | Les 4 éléments ci-dessus. Date de publication au format `d MMM yyyy` (ex. « 3 déc. 2026 », locale fr_FR). |
| Hors ligne / données anciennes (D-03) | Identique à Normal ; la ligne « données du … » reste affichée telle quelle (pas de bandeau d'erreur, pas de couleur d'alerte). Elle est toujours visible en Normal également (information discrète permanente). |
| Base vide (D-07) | Catégorie, date et « données du » masqués (`GONE`). Un seul texte, 14sp, couleur titre, 3 lignes max : « Ouvrez VigilConso pour charger les rappels ». Icône conservée à gauche du texte. |
| Prefs corrompues/absentes | Traité comme Base vide (lecture défensive `getString(..., null)`). |
| Aperçu dans le sélecteur de widgets | `previewLayout` = même layout avec texte d'exemple fixe ; `description` = « Le dernier rappel produit. » |

Interactions :
- Un appui sur n'importe quelle zone de la carte : ouvre `RappelDetailsPage` du rappel affiché (URI `vigilconso://rappel?id=N`) ; en état vide ouvre l'accueil (`vigilconso://home`). Retour arrière -> accueil de l'app (D-08).
- Aucun bouton d'actualisation, aucun second point d'appui (D-09).
- Retour visuel du clic : ripple système si disponible via `android:foreground="?android:attr/selectableItemBackground"` sur la racine ; sinon aucun.
- Accessibilité : `contentDescription` sur la racine = « Dernier rappel : {titre}, {catégorie}. Ouvrir la fiche » (état vide : « Ouvrir VigilConso »). Icône décorative (`importantForAccessibility=no`).

---

## Copywriting Contract

| Element | Copy |
|---------|------|
| Primary CTA | Aucun bouton ; l'appui sur la carte ouvre la fiche (pas de libellé affiché) |
| Empty state heading | (aucun titre séparé) |
| Empty state body | Ouvrez VigilConso pour charger les rappels |
| Ligne de fraîcheur | données du {d MMM} à {HH:mm} (ex. « données du 4 déc. à 14:30 ») |
| Titre de repli | Produit sans nom |
| Nom du widget (label sélecteur) | VigilConso — Dernier rappel |
| Description du sélecteur | Le dernier rappel produit. |
| Error state | Pas d'état d'erreur dédié : en cas de problème réseau, le dernier rappel connu et sa ligne « données du … » restent affichés ; si aucune donnée, le message d'état vide ci-dessus (prochaine étape : ouvrir l'app) |
| Destructive confirmation | Aucune action destructrice dans cette phase |

Les chaînes vont dans `res/values/strings.xml` (français uniquement, comme l'app). Le texte « données du … » et la date sont formatés côté Dart (`SyncDateFormat.absolute`, `d MMM yyyy`) et lus dans les prefs.

---

## Registry Safety

| Registry | Blocks Used | Safety Gate |
|----------|-------------|-------------|
| shadcn official | aucun (non applicable) | not required |
| Third-party | aucun | not applicable — dépendance pub `home_widget` ^0.10.0 déjà évaluée dans 05-RESEARCH.md |

---

## Décisions par défaut prises ici (discrétion, D-05)

- Une seule taille redimensionnable 3x1 par défaut.
- Palette dérivée de Material 3 seed #CC1421, rouge de marque en accent restreint ; valeurs claires/sombres ci-dessus à valider sur appareil (UAT).
- Police système Roboto, pas de police embarquée.
- Ligne « données du … » toujours visible (pas seulement hors ligne), car le texte est figé à l'écriture et le widget ne connaît pas l'état réseau.

---

## Checker Sign-Off

- [ ] Dimension 1 Copywriting: PASS
- [ ] Dimension 2 Visuals: PASS
- [ ] Dimension 3 Color: PASS
- [ ] Dimension 4 Typography: PASS
- [ ] Dimension 5 Spacing: PASS
- [ ] Dimension 6 Registry Safety: PASS

**Approval:** pending
