# Phase 8 — UI Review

**Audited:** 2026-12-07
**Baseline:** `08-UI-SPEC.md` (approuvé)
**Screenshots:** non capturées (pas de serveur de développement)

**Méthode :** lecture du code, plus deux tests de widgets temporaires hors du projet (police Inter chargée, barre d'état simulée de 32 px) pour mesurer les troncatures, le repli de l'en-tête et le tirer-pour-actualiser. Chaque constat précise s'il est « mesuré », « calculé » ou « lu dans le code ». Aucun rendu sur appareil.

---

## Pillar Scores

| Pillar | Score | Key Finding |
|--------|-------|-------------|
| 1. Copywriting | 3/4 | Libellés du contrat conformes ; texte indicatif de recherche tronqué à 360 dp |
| 2. Visuals | 2/4 | « Catégories » coupé en deux lignes dès 115 %, titre sous la barre d'état au repli, 5e catégorie hors champ |
| 3. Color | 3/4 | Tokens du thème respectés ; quelques écarts à la liste d'usage de l'accent et au traitement des erreurs |
| 4. Typography | 3/4 | Rôles respectés sauf les secondes lignes d'état en 12 px au lieu de 14 |
| 5. Spacing | 3/4 | Échelle `AppSpacing` respectée ; écart manquant dans l'état vide |
| 6. Experience Design | 2/4 | Tirer-pour-actualiser inopérant sur un suivi vide hors ligne ; « Rafraîchir » sans retour visible |

**Overall: 16/24**

---

## Top 3 Priority Fixes

1. **BLOCKER — Tirer-pour-actualiser inopérant sur la liste d'un suivi vide hors ligne** (mesuré : 0 appel, contre 1 avec un contenu simple). L'utilisateur revenu en ligne tire vers le bas sans effet, alors que le contrat § 3 exige ce geste. Correctif : dans `follow_rappels_screen.dart:49-51`, donner `const OfflineEmptyState()` directement à `PullToRefresh`, sans `_scrollable(...)` ; son `SingleChildScrollView` interne est déjà toujours défilable. Ajouter un test qui fait le geste.
2. **WARNING — En-têtes de section cassés avec un texte agrandi** (mesuré). À 360 dp et 115 %, « Catégories » (136 px nécessaires, 127 disponibles) passe sur deux lignes, donc coupé au milieu du mot ; à 130 %, 106 px disponibles pour 153. Correctif : dans `section_header.dart:59-64`, décider le repli en mesurant titre et action (`TextPainter`, ou `Wrap` avec `spaceBetween`) au lieu des seuils fixes 320 px / 1,3.
3. **WARNING — « Rafraîchir » sans retour ni blocage** (lu dans le code). Les cartes restent affichées, le bouton reste actif, et le bandeau de synchronisation est en haut de page, souvent hors champ depuis la section. Correctif : état `_refreshing` dans `home_screen.dart:107-120`, passé à `AppButton(loading: _refreshing)` ligne 274.

---

## Detailed Findings

### Pillar 1: Copywriting (3/4)

Les libellés du contrat vérifiés dans le code (slogan, recherche, sections, boutons, invitation, états vide et erreur, notifications, interrupteur) sont identiques et accentués.

- **WARNING (mesuré)** : « Rechercher un produit, une marque... » est tronqué à 360 dp dès 100 % (255 px nécessaires, 224 disponibles) et à 320 dp (184). L'utilisateur perd « marque ». Raccourcir, par exemple « Produit ou marque... » (modification du contrat à valider).
- **WARNING (mesuré)** : le slogan est tronqué à 320 dp (303 pour 288) et à 360 dp dès 115 %. L'ellipse est prévue au contrat ; la perte de « protégée » reste visible.
- **WARNING** : trois textes ajoutés par les correctifs ne figurent pas au contrat (`home_screen.dart:250`, `follow_summary_section.dart:21-22`, `follow_rappels_screen.dart:119`). Les valider et les inscrire à l'UI-SPEC.
- **WARNING** : si les abonnements sont illisibles, l'accueil annonce « Compteurs indisponibles » (`follow_summary_section.dart:49-55`) alors que la liste des suivis elle-même manque. `alertes_screen.dart:105` dit « Impossible de lire vos abonnements. » sans proposer de suite.

### Pillar 2: Visuals (2/4)

- **WARNING (mesuré)** : en-têtes de section, voir fix 2.
- **WARNING (mesuré)** : pendant le repli, le titre remonte dans la barre d'état. Après 30 px de défilement, « VigilConso » est à y = 12 pour une barre de 32 px, encore opaque à environ 60 % : il chevauche l'heure et la batterie. `home_header_delegate.dart:118-134` : placer ce bloc dans un `ClipRect` positionné à `top: metrics.topPadding`.
- **WARNING (calculé)** : à 360 dp, la rangée de catégories offre 328 px ; quatre entrées de 72 + 8 en occupent 320. « Maison » est entièrement hors champ, sans amorce de défilement (`categories_row.dart:40-54`). Faire déborder la rangée jusqu'au bord de l'écran, ou répartir les cinq entrées quand elles tiennent.
- **WARNING (lu dans le code)** : entre la moitié et la fin du repli, le menu reste visible mais ne répond plus (`home_header_delegate.dart:100,124`). Conforme au contrat, mais ambigu si le défilement s'arrête là. Atteindre une opacité nulle à t = 0,5 réglerait aussi l'écart.
- **WARNING (lu dans le code, rendu non vérifié)** : `ShimmerLoading` applique un dégradé opaque en `srcATop` sur toute la carte, ce qui devrait effacer la structure de `_AlertCardShimmer` (rectangle uni). Défaut hérité de `shimmer_loading.dart`.

Le point focal (recherche sur dégradé) et le bouton de scan avec infobulle sont conformes.

### Pillar 3: Color (3/4)

Aucune couleur en dur dans les fichiers de la phase ; pastilles à 0 et supérieures à 0 conformes ; icônes d'état adaptées au thème sombre dans le code (à confirmer sur appareil).

- **WARNING** : l'icône de la carte notifications utilise `primary` (`notifications_card.dart:28`), usage absent de la liste réservée à l'accent.
- **WARNING** : les échecs ne sont pas traités de la même façon. « Alertes non actualisées » et « Liste non actualisée » sont en `error`, « Compteurs non actualisés / indisponibles » en couleur de texte normale (`follow_summary_section.dart:117,121`). Dans un résumé de sécurité, un compte périmé passe facilement inaperçu.
- **Note, hors périmètre** : le badge de l'onglet Accueil (`main_screen.dart`) garde la couleur par défaut de `Badge`, rouge, alors que le rouge est réservé au risque et aux erreurs.

### Pillar 4: Typography (3/4)

Titre en `titleLarge`, cartes en `titleSmall`, libellés en `bodySmall`, aucune graisse surchargée dans les fichiers de l'accueil.

- **WARNING** : le contrat attribue `bodyMedium` aux états ; les secondes lignes d'erreur et d'état vide sont en `bodySmall` (`home_screen.dart:237,242`).
- **WARNING** : hors ligne, la même mention apparaît en 12 px sur l'accueil et en 11 px sur la liste d'un suivi (`OfflineLimitNotice`, composant partagé imposé par le contrat).
- **Note** : le compteur de non-lus reste en 11 px / 800 (`AppBadge`) ; le contrat demandait d'en vérifier la lisibilité, ce qui reste à faire sur appareil.

### Pillar 5: Spacing (3/4)

Marge de page 16, écarts de section 24, `margin: EdgeInsets.zero` sur les cartes de l'accueil, dimensions propres nommées (80, 72, 56, 48). Hauteurs d'en-tête conformes.

- **WARNING** : aucun écart entre les deux lignes de l'état vide (`home_screen.dart:240-243`), alors que l'état d'erreur en a un de 4 px. Les deux textes n'ont pas non plus de `textAlign: center` s'ils passent à la ligne.
- **WARNING** : les squelettes détournent des tokens et des constantes sans rapport comme dimensions (`home_screen.dart:344-351` : `kLatestAlertThumbSize * 1.5` pour une largeur de texte ; `follow_summary_section.dart:220` : taille du spinner pour la hauteur d'une barre).

### Pillar 6: Experience Design (2/4)

Points solides : états chargement, erreur, vide, périmé et hors ligne distincts ; un compte inconnu n'est jamais affiché comme 0 ; libellés de lecteur d'écran sur les lignes de suivi ; interrupteur et bouton bloqués pendant la bascule.

- **BLOCKER (mesuré)** : tirer-pour-actualiser, voir fix 1. Une synchronisation automatique réussie recharge aussi la liste, ce qui limite l'impact sans rétablir le geste. `OfflineEmptyState` est utilisé par d'autres écrans, non testés ici.
- **WARNING** : « Rafraîchir », voir fix 3.
- **WARNING (calculé)** : le squelette des suivis mesure environ 112 px contre environ 219 px pour trois lignes chargées ; « Dernières alertes » saute vers le bas. Il n'est pas animé, contrairement aux autres squelettes (`follow_summary_section.dart:213-234`). Reprendre trois lignes de 56 px plus la zone « Voir tout ».
- **WARNING (lu dans le code)** : le champ de recherche n'a aucun indicateur de focus hormis le curseur (`home_header_delegate.dart:219-222`, `BorderSide.none` sans `focusedBorder`). Gênant au clavier sur bureau et web.
- **WARNING** : le menu estompé reste atteignable au clavier (IN-04 de la revue de code, non corrigé).
- **WARNING (lu dans le code)** : avec plus de trois suivis, les comptes inconnus sont triés en dernier, donc masqués ; la mention « Compteurs indisponibles » s'affiche sans aucun « — » visible.
- **Note (produit)** : l'icône de scan ouvre `BarcodeScannerPage`, qui demande un second appui sur « Scanner un produit » avant la caméra. Conforme au contrat, mais deux gestes pour un raccourci.

Les six essais sur appareil de `08-HUMAN-UAT.md` sont toujours en attente.

Registry audit : sans objet (Flutter, pas de `components.json`).

---

## Files Audited

- `lib/screens/home_screen.dart`, `follow_rappels_screen.dart`, `alertes_screen.dart`, `main_screen.dart`, `barcode_scanner.dart`
- `lib/widgets/home/` (les six fichiers)
- `lib/widgets/app_menu.dart`, `offline_empty_state.dart`, `offline_image.dart`, `pull_to_refresh.dart`, `rappel_card.dart`, `shimmer_loading.dart`, `sync_status_banner.dart`, `sync_status_bar.dart`
- `lib/providers/follow_summary_provider.dart`, `notifications_provider.dart`, `navigation_provider.dart`, `read_status_provider.dart`
- `lib/design/` (thème, typographie, couleurs, espacements, composants partagés)
