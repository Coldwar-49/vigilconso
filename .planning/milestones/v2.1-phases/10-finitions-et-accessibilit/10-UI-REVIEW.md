# Phase 10 : revue UI (finitions et accessibilité)

**Audit :** 2026-12-08
**Référence :** `10-UI-SPEC.md` (statut « draft », non approuvé), lu avec les décisions de la phase 09.1 ; `09-UI-SPEC.md` pour ce que la phase 10 ne redéfinit pas
**Captures :** aucune. Audit demandé sur le code seul ; aucune commande Flutter lancée, aucun appareil.

Les constats de comportement et de mise en page sont **déduits du code, non reproduits**. Les résultats de tests cités viennent de `10-VERIFICATION.md` et `10-REVIEW-FIX.md` et n'ont pas été relancés.

---

## Notes par pilier

| Pilier | Note | Constat principal |
|--------|------|-------------------|
| 1. Libellés | 3/4 | Textes du contrat appliqués ; messages d'erreur et d'état vide encore disparates ou trompeurs ailleurs |
| 2. Visuels | 2/4 | Résultat de scan « produit rappelé » sans accès à la fiche |
| 3. Couleur | 3/4 | Palette et contrastes conformes ; accent employé hors de sa liste |
| 4. Typographie | 3/4 | Échelle respectée ; informations de fraîcheur en 11 px |
| 5. Espacements | 2/4 | Cartes décalées de 12 px sur la fiche et le contact, déjà signalé en phase 9 |
| 6. Expérience | 2/4 | Filtre « Lus » donnant un faux « Aucun résultat » à la première recherche |

**Total : 15/24**

Le contrat de la phase 10 est **appliqué pour l'essentiel** : états partagés, libellés listés, localisation française, libellés sémantiques, cible « Réessayer » à 48 dp, fondu partagé et réduction des animations. Les notes de 2 viennent surtout de défauts antérieurs à la phase, restés dans les écrans qu'elle a retouchés.

**Ajustement 09.1 :** les exigences liées aux niveaux de risque sont caduques. En particulier « 2 lignes sur les cartes » pour `RiskBadge` est remplacé par le texte entier (09.1 D-06). Ce n'est pas compté comme un écart.

---

## Correctifs prioritaires

### Les 3 premiers

1. **B1 : le filtre « Lus » vide la première recherche.** L'écran affirme « Aucun rappel ne correspond à votre recherche » alors que des rappels existent. Le filtre « Non lus » laisse à l'inverse passer les rappels lus. Cause : `_readIds` est vide au premier filtrage (`search_screen.dart:77`), `initState` ne le charge pas (`:89-102`) et `_showResults` ne le charge qu'après avoir filtré (`:209`, `:216`). Le filtre étant mémorisé d'une session à l'autre, le cas se reproduit à chaque ouverture. Correctif : attendre `_loadReadStatus()` avant d'appliquer le filtre, avec un test d'écran (les tests actuels ne couvrent que la fonction `applyReadFilter`).
2. **B2 : un produit scanné et rappelé mène à une impasse.** La carte du résultat (`scan_result_view.dart:121-150`) n'est pas cliquable. L'URL est en couleur de lien (`:145`) mais seulement sélectionnable. L'utilisateur n'atteint ni les consignes de sécurité ni la fiche officielle sans copier l'adresse ou refaire une recherche. Conforme à P9 (« pas de navigation nouvelle ») : **une décision de l'utilisateur est nécessaire**. Correctif proposé : ouvrir `RappelDetailsPage` au toucher de la carte.
3. **B3 : le formulaire de contact échoue sans configuration de build.** Sans `--dart-define=NEWSLETTER_API_URL`, l'envoi vise `http://10.0.2.2:3000` (`contact_screen.dart:269`), adresse d'émulateur. La configuration du build publié n'a pas été vérifiée. Déjà différé « avant publication » par `09.1-CONTEXT.md`. Correctif : fournir une URL https de production, ou remplacer le formulaire par un lien `mailto:`.

### Ensuite

4. **S1 à S3 :** `margin: EdgeInsets.zero` sur les cartes de la fiche et du contact, alignement des catégories.
5. **W1 :** autorisation de la caméra demandée au lancement, avant toute intention de scanner.
6. **W2 et W3 :** puces de filtre absentes des états vides ; suggestions qui recouvrent les résultats.

---

## Constats détaillés

Gravité : **Bloquant** (empêche une tâche), **Avertissement**, **Mineur**. « Antérieur » = présent avant la phase 10 ou déjà relevé par `09-UI-REVIEW.md`.

### Pilier 1 : libellés (3/4)

Conforme au contrat : description et version « À propos », singulier « 1 autre rappel trouvé », « ATTENTION : produit rappelé ! », suppression de l'emoji, dates `dd/MM/yyyy`, libellés de catégorie, « e-mail », « Image indisponible », nom « VigilConso » (Android et iOS), titres d'erreur sans point.

| ID | Gravité | Constat |
|----|---------|---------|
| L1 | Avertissement | Le Fil vide dit « Ajoutez des marques ou catégories » (`mes_alertes_screen.dart:121-123`), y compris quand l'utilisateur a déjà des abonnements sans rappel correspondant. Distinguer les deux cas. |
| L2 | Avertissement | Le contrat demande un texte unique d'erreur réseau. Restent « Erreur réseau. Réessayez. » et « Erreur serveur. » (`contact_screen.dart:300`, `:308`), « Erreur lors du scan. Réessayez. » (`barcode_scanner.dart:216`). Le contact affiche aussi tel quel le `message` renvoyé par le serveur (`:290`, `:300`). |
| L3 | Mineur | « ... » et « … » coexistent : « Scan en cours... », « Consultation de la base de rappels... », « Vérification en cours... » contre « Synchronisation… » et « Samsung… ». |
| L4 | Mineur | Guillemets droits dans « Marque "x" suivie / retirée » (`rappel_details_page.dart:91`, `alertes_screen.dart:253`), « » ailleurs. |
| L5 | Mineur | « Rafraîchir » (accueil, état vide de catégorie) et « Actualiser » (barre de la liste) désignent la même action. |
| L6 | Mineur, antérieur | Deux formules pour une donnée absente (« Non spécifié », « Information non disponible ») ; deux replis de titre (« Produit sans nom » sur les cartes, « Produit non spécifié » sur la fiche, `:527`). |
| L7 | Mineur | Favoris illisibles : message « Réessayez. » au-dessus d'un bouton « Réessayer » (`favorites_screen.dart:123`). « © 2025 » est resté dans les mentions (hors périmètre déclaré). |

### Pilier 2 : visuels (2/4)

Conforme : un seul squelette `RappelCardShimmer` pour les listes, squelette du résumé animé, états vide et erreur à la même composition, icônes seules pourvues d'une infobulle.

| ID | Gravité | Constat |
|----|---------|---------|
| B2 | **Bloquant**, antérieur | Voir les correctifs prioritaires. |
| V1 | Avertissement | Les mêmes catégories n'ont pas la même icône : « Alimentation » et « Sport et loisirs » utilisent `restaurant` et `sports_basketball` (`categories_screen.dart:22`, `:49`) contre `fastfood` et `sports_soccer` sur l'accueil et les suivis (`category_icons.dart`). Utiliser `categoryIconFor` partout. |
| V2 | Avertissement, antérieur | Image plein écran sans zoom (aucun `InteractiveViewer` dans `lib/`), alors qu'elle sert à lire un lot ou une étiquette. |
| V3 | Mineur, antérieur | Produit rappelé : deux icônes d'alerte superposées (80 px en tête, 32 px dans le résultat). |
| V4 | Mineur, antérieur | `OutlineInputBorder()` local (`filter_panel.dart:191`, `alertes_screen.dart:71`) : rayon différent des autres champs. Catégories, scanner et onboarding ne bornent pas leur largeur à 640. |

### Pilier 3 : couleur (3/4)

Conforme : points inactifs de l'onboarding passés à `outline`, tests de contraste ajoutés sur le fond de page, badge de danger neutre, rouge réservé aux erreurs, au destructif et au résultat de scan. La répartition 60/30/10 est tenue sur les écrans de liste et de détail d'après les rôles de couleur utilisés ; non jugée visuellement.

| ID | Gravité | Constat |
|----|---------|---------|
| C1 | Avertissement | `primary` hors de la liste réservée : URL du scan (`scan_result_view.dart:145`), tuiles de catégories de l'accueil, logo « À propos », icône de la carte notifications. |
| C2 | Mineur, antérieur | « NON LU » et « NOUVEAU » ont le même style : les deux statuts se distinguent mal. |
| C3 | Mineur | `Colors.black` et `Colors.white` en dur dans la vue plein écran (`rappel_details_page.dart:218`, `:233`). |
| C4 | À vérifier | La matrice d'accessibilité ne tourne qu'en thème clair (`10-VERIFICATION.md`, avertissement 5). Le contrôle visuel en sombre reste en attente. |

### Pilier 4 : typographie (3/4)

Conforme : `copyWith(fontWeight)` retiré de `first_launch_offline_view.dart`, titres de carte sur 4 lignes à partir de 150 %, nom de suivi sur 2 lignes, messages de validation sur 3 lignes. Tailles courantes observées : 11, 12, 14, 16 et 22 px.

| ID | Gravité | Constat |
|----|---------|---------|
| T1 | Avertissement, antérieur | La limite des 30 jours (`offline_empty_state.dart:29`) et l'état de synchronisation (`sync_status_bar.dart:26`) sont en `labelSmall` 11 px, alors que le contrat demande `bodySmall` pour les informations partielles. Le résumé des suivis affiche le même texte en `bodySmall`. |
| T2 | Mineur | `AppBadge` demande la graisse 800 (`app_badge.dart`), exception héritée de P9, mais Inter n'est embarquée que jusqu'à 700 (`pubspec.yaml`). Le rendu réel ne sera donc pas du 800. |
| T3 | À vérifier | À 200 %, des textes restent abrégés (titres de barre, nom de suivi long, textes indicatifs). Les titres de barre et le slogan sont des exceptions acceptées ; les autres sont listés par `10-VERIFICATION.md`. |

### Pilier 5 : espacements (2/4)

Conforme : tokens `AppSpacing` employés, listes à marge 16 et écart 8, `OverflowBar` des filtres et de la barre de synchronisation, en-têtes de liste défilants, pagination en `Flexible`.

Les trois premiers constats ont été relevés par `09-UI-REVIEW.md` (S1 à S3) comme non couverts par la phase 10, et sont toujours présents.

| ID | Gravité | Constat |
|----|---------|---------|
| S1 | Avertissement | Fiche : `AppCard` sans `margin` (`rappel_details_page.dart:381`, `:521`) hérite de `cardTheme.margin` (12 / 4). Cartes à 28 px des bords, image à 16 px ; écart entre blocs de 24 au lieu de 16. |
| S2 | Avertissement | Contact : même cause (`contact_screen.dart:67`, `:203`). Cartes en retrait de 12 px par rapport au titre, champs plus étroits. |
| S3 | Avertissement | Catégories : en-tête à 28 px, cartes à 16 px, écart entre cartes de 16 au lieu de 8 (`categories_screen.dart:81-114`). |
| S4 | Mineur | Marge de page de 24 au lieu de 16 sur Scanner, À propos et Contact ; `minWidth: 250` en dur (`barcode_scanner.dart:309`). |

### Pilier 6 : expérience (2/4)

Conforme : accueil avec erreur, vide et hors ligne distincts ; « Réessayer » sur la liste d'un suivi ; erreurs de caméra en `StateMessage` ; erreurs annoncées (`liveRegion`) ; carte lue avec un libellé unique et un rôle de bouton ; réduction des animations appliquée aux mouvements du contrat ; aucune exception brute vue, hormis le message serveur de L2 ; suppression de tous les favoris confirmée.

| ID | Gravité | Constat |
|----|---------|---------|
| B1 | **Bloquant**, antérieur | Voir les correctifs prioritaires. |
| B3 | **Bloquant sous condition**, antérieur | Voir les correctifs prioritaires. |
| W1 | Avertissement fort | `IndexedStack` construit tous les onglets (`main_screen.dart:57`), dont le scanner, qui demande la caméra dans `initState` (`barcode_scanner.dart:62`). La demande tombe donc à l'arrivée dans l'application. La demande de notifications est en outre attendue avant `runApp` (`main.dart:54`), donc avant tout écran. Demander chaque autorisation au moment de l'usage. |
| W2 | Avertissement, antérieur | Les puces de filtre ne sont rendues que dans la liste de résultats (`search_screen.dart:727`). Dans l'état vide, qui demande de « supprimer des filtres », elles disparaissent. |
| W3 | Avertissement | Suggestions : la réponse est appliquée sans vérifier que le texte ou la recherche n'a pas changé (`search_screen.dart:155-165`), elle peut recouvrir des résultats déjà demandés. « Effacer » (`:435-443`) ne vide ni les suggestions ni l'état de chargement et n'invalide pas la réponse en vol (limite notée par `10-REVIEW-FIX.md`). |
| W4 | Avertissement | Scan en échec de consultation : carte grise sans titre (`scan_result_view.dart:80`), pas le `StateMessage` d'erreur du contrat commun. |
| W5 | Avertissement | Résumé des suivis en erreur : simple carte de texte (`follow_summary_section.dart:55-59`), sans annonce ni bouton. La seule reprise indiquée est « Tirez vers le bas » ; le bouton « Rafraîchir » plus bas la permet aussi, sans que le texte le dise. La liste d'un suivi vide ou non actualisée ne propose que le geste. |
| W6 | Avertissement | Les squelettes de chargement n'ont aucun libellé sémantique : un lecteur d'écran n'annonce pas le chargement. Non demandé par le contrat. |
| W7 | Avertissement, antérieur | Caméra refusée : aucun bouton vers les réglages (déjà différé). |
| W8 | Avertissement, antérieur | « Suivre cette marque » ne fait rien, sans message, si la marque est vide (`rappel_details_page.dart:86`) ; l'icône ne montre pas qu'une marque est déjà suivie. |
| W9 | Avertissement, antérieur | Aucun `PopScope` : le retour système en plein écran quitte probablement la fiche (hors périmètre déclaré). |
| W10 | À vérifier | Feuille de filtres : aucune prise en compte du clavier (`filter_panel.dart:138`). Le champ « Marque / mot-clé » et les boutons peuvent se trouver masqués. |
| W11 | Mineur | « Réessayer » de la liste d'un suivi ne montre aucune activité (IN-02 de `10-REVIEW.md`, non traité). Une photo en échec reste annoncée « agrandir » (IN-03). |

---

## Essais manuels à ajouter à `10-HUMAN-UAT.md`

Les sept essais existants sont en attente. Ajouter :

- rouvrir la recherche avec le filtre « Lus » mémorisé, puis chercher un rappel déjà consulté (B1) ;
- scanner un produit rappelé et tenter d'atteindre les consignes (B2) ;
- envoyer un message depuis un build release (B3) ;
- premier lancement : relever l'ordre et le moment des demandes d'autorisation (W1) ;
- saisir une marque dans les filtres, clavier ouvert, sur un petit écran (W10).

Aucun registre de composants tiers (projet Flutter) : audit des registres sans objet.

---

## Fichiers examinés

- `lib/screens/` : accueil, liste, recherche, fiche, scanner, alertes, Fil, suivi, favoris, catégories, À propos, contact, onboarding, écran principal
- `lib/widgets/` : états, squelettes, fondu, cartes, filtres, synchronisation, menu, barre de recherche, image hors ligne, blocs de l'accueil
- `lib/design/` : thème, typographie, couleurs, espacements, animations, composants
- `lib/main.dart`, `lib/utils/` (constantes, libellés, identification des produits), `lib/providers/mes_alertes_provider.dart`
- `pubspec.yaml`, `AndroidManifest.xml`, `Info.plist` (recherches ciblées)
- Documents des phases 9, 09.1 et 10 ; `test/design/contrast_test.dart`, `test/filter_logic_test.dart` (extraits)
