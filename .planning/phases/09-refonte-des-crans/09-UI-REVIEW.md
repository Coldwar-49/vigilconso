# Phase 9 — Revue UI (refonte des écrans)

**Audit :** 2026-12-08
**Référence :** `09-UI-SPEC.md` (approuvé)
**Captures :** aucune. Aucun serveur sur les ports 3000, 5173 et 8080, aucun appareil. Audit par lecture du code ; aucune commande Flutter lancée.
**Compléments :** manifeste Android fusionné présent dans `build/` (release, 2026-12-06) et lecture de l'API publique RappelConso (19 434 fiches, le 2026-12-08) pour confronter le code au format réel des données.

Les constats de mise en page et de comportement sont **déduits du code, non reproduits** sur appareil.

---

## Notes par pilier

| Pilier | Note | Constat principal |
|--------|------|-------------------|
| 1. Libellés | 2/4 | Messages et étiquettes factuellement faux (« DDM », « Aucun rappel dans la catégorie ») |
| 2. Visuels | 2/4 | Le badge de risque, point focal de la fiche, est probablement sous la ligne de flottaison et toujours neutre |
| 3. Couleur | 3/4 | Répartition conforme ; la couleur de risque n'apparaît jamais sur les données réelles |
| 4. Typographie | 3/4 | Échelle respectée ; informations de fraîcheur en 11 px |
| 5. Espacements | 2/4 | Cartes de la fiche et du contact décalées de 12 px (marge du thème non annulée) |
| 6. Expérience | 1/4 | Liens officiels inopérants sur Android 11+, lots et codes-barres absents, filtre de risque sans résultat |

**Total : 13/24**

La refonte suit globalement le contrat : composants partagés, états, libellés des états vides, ordre des blocs. La note basse vient surtout de défauts de contenu et de comportement, souvent antérieurs à la phase, situés dans les écrans refondus.

**Couverture phase 10** (colonne « P10 ») : **Oui** = traité par `10-UI-SPEC.md` ; **Partiel** ; **Non** = à ajouter.

---

## Correctifs prioritaires

### Les 3 premiers

1. **B1 — « Fiche officielle » et « Affichette PDF » ne font probablement rien sur Android 11+.** L'action principale de l'application échoue sans message. Ajouter dans `AndroidManifest.xml`, sous `<queries>`, une intention `android.intent.action.VIEW` avec `<data android:scheme="https"/>` ; ou appeler `launchUrl` directement et afficher un message s'il renvoie faux.
2. **B2 — La fiche ne montre ni les numéros de lot ni les codes-barres, et étiquette « DDM » des dates qui n'en sont pas.** L'utilisateur ne peut pas savoir si son exemplaire est concerné. Découper `identification_produits` (`GTIN$lot$type de date$date`) et afficher chaque partie avec son vrai type.
3. **B3 — Le niveau de risque n'est reconnu sur aucune fiche réelle.** Le filtre « Grave / Modéré / Faible » ne renvoie rien. Retirer ce filtre et le libellé « Risque non précisé », ou définir une table de correspondance validée par l'utilisateur à partir des valeurs réelles.

### Ensuite

4. **B4** — Le bouton flottant « Actualiser » recouvre « Page suivante ».
5. **B5** — Une recherche sans résultat affirme que la catégorie n'a aucun rappel.
6. **W1** — Les risques contenant des virgules sont découpés en fragments (6,2 % des fiches). La décision D-10 de la phase 10 ne les couvre pas.

---

## Bloquants

| ID | P10 | Constat |
|----|-----|---------|
| B1 | **Non** | `rappel_details_page.dart:116` et `:432` appellent `canLaunchUrl` sans branche d'échec. Le manifeste fusionné release (`targetSdkVersion` 36) ne déclare dans `<queries>` que `PROCESS_TEXT`. Sans déclaration `https`, `canLaunchUrl` renvoie faux sur Android 11+. À confirmer sur appareil. |
| B2 | **Non** | « Lots concernés » (`rappel_details_page.dart:368-374`) affiche `conditionnements`, c'est-à-dire l'emballage (« emballage carton »). Les lots et GTIN sont dans `identification_produits`, dont seule une date est extraite (`:482`, `:636-661`). Le repli `:653-658` prend toute date : `date limite de consommation$2027-01-29` s'affiche « DDM : 2027-01-29 », et `vendu entre le 17/11/2026 et le 3/12/2026` s'affiche « DDM : 17/11/2026, 3/12/2026 ». Le commentaire `:473-474` (« la donnée est dans Lots concernés ») induit en erreur sur les lots. |
| B3 | **Non** | `RiskLevel.fromText` (`design/risk.dart`) cherche « grave », « modéré », « faible », etc. Aucune des 19 434 valeurs de `risques_encourus` ne les contient. Donc : tous les badges sont gris avec l'icône « ? », le lecteur d'écran annonce « Risque non précisé : listeria monocytogenes… », et `applyRiskFilter` (`search_screen.dart:29-43`) vide toujours la liste. P9 mentionnait le cas « Listeria » sans voir qu'il est général. |
| B4 | **Non** | `rappel_screen.dart:327-354` place la pagination au bas du corps et `:364-368` pose un `FloatingActionButton.extended` par-dessus. Estimation à 360 dp : « Page suivante » occupe environ x = 231 à 279, le bouton flottant commence vers x = 206, aux mêmes hauteurs. Les tests ne touchent ce bouton qu'à 800 dp de large. Antérieur à la phase (présent en `869d625`). Correctif : intégrer la pagination à la liste, ou supprimer le bouton flottant (le tirer-pour-actualiser existe). |
| B5 | **Non** | `rappel_screen.dart:268-281` : le même état vide sert quand la recherche locale ne trouve rien. L'écran dit « Aucun rappel dans la catégorie « Alimentation » » alors que seul le texte saisi n'a pas de correspondance, parmi les 100 fiches chargées au plus (`rappel_service.dart:30`). Prévoir un état « Aucun résultat pour « {texte} » » avec « Effacer la recherche ». |

---

## Constats détaillés

### Pilier 1 : libellés (2/4)

Les textes d'état de P9 sont repris fidèlement (catégorie, recherche, historique, Fil, favoris, confirmation destructive). Voir B2, B3 et B5 pour les textes faux.

| ID | Gravité | P10 | Constat |
|----|---------|-----|---------|
| L1 | Avertissement | **Non** | Trois formules pour une donnée absente sur la même fiche : « Non spécifié », « Information non disponible », « Non disponible ». Les lignes vides sont toutes affichées. |
| L2 | Avertissement | **Partiel** | Les valeurs de l'API sont en minuscules (titres, marques, motif, distributeurs, risque sur les cartes). P10 ne met la majuscule qu'aux catégories. |
| L3 | Avertissement | **Oui** | Dates brutes sur la fiche et le scan (`scan_result_view.dart:132`) ; « Publié » montre par exemple `2026-12-08T16:33:34+00:00`. |
| L4 | Avertissement | **Oui** | « ATTENTION: Produit rappelé! » (`:87`), « 1 autres rappels trouvés. » (`:103`), emoji lu à voix haute, « Adresse email », « Ex: Nestlé », « Image non disponible ». |
| L5 | Avertissement | **Oui** | À propos : version « 1.0.0 », description sans rapport avec l'application, site web erroné. |
| L6 | Avertissement | **Oui** | Points finaux et textes d'erreur différents entre recherche, suivi et abonnements ; accueil « Aucune alerte disponible. » hors ligne (`home_screen.dart:257`). |

### Pilier 2 : visuels (2/4)

| ID | Gravité | P10 | Constat |
|----|---------|-----|---------|
| V1 | Avertissement | **Non** | P9 désigne « le titre et le badge de risque » comme point focal de la fiche. Le bloc image (280 px plus légende), puis la carte titre / marque / référence, repoussent probablement le badge sous la ligne de flottaison à 360 x 640. Le badge est en 11 px. Proposition : badge dans la carte titre. |
| V2 | Avertissement | **Non** | Résultat de scan : l'URL est en couleur primaire (`scan_result_view.dart:135`) et ressemble à un lien, mais n'est pas cliquable. Aucune voie vers la fiche détail. Conforme à P9 (« lien sélectionnable, pas de navigation nouvelle »), mais c'est une impasse pour un produit rappelé. |
| V3 | Avertissement | **Non** | Scanner, produit rappelé : deux icônes d'alerte superposées (80 px en tête de page, 32 px dans le résultat). |
| V4 | Avertissement | **Non** | Catégories, Scanner et onboarding ne bornent pas leur contenu à 640 (P9 « Sur écran large »). |
| V5 | Mineur | **Non** | Champs « Marque / mot-clé » (`filter_panel.dart:206`) et « Suivre une marque » (`alertes_screen.dart:57`) : `OutlineInputBorder()` local, rayon différent des champs du thème. |

### Pilier 3 : couleur (3/4)

Conforme : plus de rouge sur les titres et fonds de la fiche (D-04), `AppBar` des favoris au thème, rouge réservé aux erreurs, au destructif et au risque, palette d'accents conservée. P10 vérifie les contrastes.

| ID | Gravité | P10 | Constat |
|----|---------|-----|---------|
| C1 | Avertissement | **Non** | La hiérarchie par couleur de risque n'a aucun effet sur les données réelles (B3). |
| C2 | Mineur | **Non** | L'URL du scan utilise `primary`, hors de la liste d'usages réservés à l'accent. |
| C3 | Mineur | **Non** | « NON LU » et « NOUVEAU » ont exactement le même style : les deux statuts se distinguent mal. |
| C4 | Mineur | **Oui** | Points inactifs de l'onboarding trop pâles (`outlineVariant`). |

### Pilier 4 : typographie (3/4)

Les écrans utilisent les styles du thème ; `headlineSmall` a disparu.

| ID | Gravité | P10 | Constat |
|----|---------|-----|---------|
| T1 | Avertissement | **Partiel** | `labelSmall` (11 px) pour la limite des 30 jours (`offline_empty_state.dart:29`) et l'état de synchronisation (`sync_status_bar.dart:26`), hors des exceptions P9. P10 demande `bodySmall` pour les informations partielles, sans citer ces deux fichiers. |
| T2 | Avertissement | **Oui** | `RiskBadge` tronqué à 2 lignes, y compris sur la fiche ; titres de carte réduits à 200 %. |
| T3 | Mineur | **Oui** | `copyWith(fontWeight)` dans `first_launch_offline_view.dart`. |

### Pilier 5 : espacements (2/4)

Les listes de rappels respectent marge 16 et écart 8.

| ID | Gravité | P10 | Constat |
|----|---------|-----|---------|
| S1 | Avertissement | **Non** | Fiche : `AppCard` sans `margin` (`rappel_details_page.dart:340`, `:455`) hérite de `cardTheme.margin` (12 / 4, `app_theme.dart:130-133`). Les cartes sont à 28 px des bords contre 16 px pour l'image, et l'écart entre blocs est de 24 au lieu de 16. Ajouter `margin: EdgeInsets.zero`. |
| S2 | Avertissement | **Non** | Contact : même cause (`contact_screen.dart:62`, `:191`). Les cartes sont en retrait de 12 px par rapport au titre et au texte, ce qui réduit aussi la largeur des champs. |
| S3 | Avertissement | **Non** | Catégories (`categories_screen.dart:80-114`) : en-tête à 28 px, cartes à 16 px ; écart entre cartes de 16 au lieu de 8. |
| S4 | Mineur | **Non** | Marge de page de 24 au lieu de 16 sur Scanner, À propos et Contact ; `minWidth: 250` en dur (`barcode_scanner.dart:253`). |

### Pilier 6 : expérience (1/4)

Chargement, vide, erreur et hors ligne sont couverts presque partout ; aucune exception brute vue à l'écran ; la suppression de tous les favoris est confirmée.

| ID | Gravité | P10 | Constat |
|----|---------|-----|---------|
| W1 | Avertissement fort | **Non** | `rappel_details_page.dart:97` et `:501-505` découpent les risques sur la virgule. 1 208 fiches en contiennent : « inertes (verre, métal, plastique…) » devient « Inertes (verre », « Métal », etc., aussi dans le texte partagé. Les cartes affichent à l'inverse le séparateur `\|` brut. Découper sur `\|` seulement, partout. |
| W2 | Information | **Partiel** | Consignes découpées sur la virgule (`:551`) : couvert par D-10 de `10-CONTEXT.md`, absent de `10-UI-SPEC.md`. Les 19 434 fiches n'ont aujourd'hui aucune virgule dans ce champ : étendre D-10 aux risques (W1). |
| W3 | Avertissement | **Non** | Recherche : retirer la dernière puce, champ vide, ne relance rien (`search_screen.dart:243`) ; la liste reste filtrée sans puce. « Réinitialiser » a le même effet (`:281-287`). |
| W4 | Avertissement | **Non** | Recherche : quand les filtres éliminent tout, les puces disparaissent avec la liste (`:561-569`) alors que le message demande de « supprimer des filtres ». Les garder au-dessus de l'état vide. |
| W5 | Avertissement | **Non** | Contact : sans `--dart-define=NEWSLETTER_API_URL`, l'envoi vise `http://10.0.2.2:3000` (`contact_screen.dart:256`) et échoue sur un vrai appareil. La configuration du build publié n'a pas été vérifiée. L'adresse e-mail affichée n'est ni cliquable ni sélectionnable. |
| W6 | Avertissement | **Non** | Caméra refusée : texte seul, aucun bouton vers les réglages. P10 restyle l'état mais garde « Scanner un produit » comme seul bouton. |
| W7 | Avertissement | **Non** | « Suivre cette marque » ne fait rien, sans message, si la marque est vide (`rappel_details_page.dart:78`) ; l'icône ne montre pas qu'une marque est déjà suivie. |
| W8 | Avertissement | **Non** | Image en plein écran sans zoom, alors que les photos servent à lire lot et étiquette. Lots et numéro de contact non copiables ou non appelables. |
| W9 | Information | **Non** | Champs reçus mais jamais affichés sur la fiche : `zone_geographique_de_vente`, `informations_complementaires`, `informations_complementaires_publiques`, `preconisations_sanitaires`. Hors du contrat P9, à décider. |
| W10 | Avertissement | **Hors périmètre P10** | Le retour système en plein écran quitte probablement la fiche (noté « non traité » par P10). `PopScope` suffirait. |
| W11 | Avertissement | **Oui** | Accueil : erreur et vide en texte brut sans « Réessayer » ; suivi en erreur sans bouton ; historique pouvant masquer les résultats. |
| W12 | Avertissement | **Oui** | Accessibilité : retour caméra sans libellé, images sans libellé, carte lue deux fois (`rappel_card.dart:199`), « Réessayer » de synchronisation sous 48 dp, textes Material en anglais, animations non désactivables, actions de filtres à 200 %. |

---

## Ce que la phase 10 ne couvre pas

À ajouter au périmètre de la phase 10 ou à un correctif préalable. Plusieurs touchent la logique ou la configuration et sortent de « présentation uniquement » : décision de l'utilisateur à prévoir.

- **Avant publication :** B1, B2, B3, B4, B5, W1.
- **Petits correctifs compatibles avec la phase 10 :** S1, S2, S3, V1, V4, V5, L1, W3, W4, T1.
- **À arbitrer :** L2, V2, W5 à W10, C3, S4.

Les essais manuels de `09-HUMAN-UAT.md` sont tous en attente. Y ajouter : ouvrir la fiche officielle sur Android 11+ (B1), passer à la page 2 sur un téléphone (B4), filtrer par « Grave » (B3), envoyer un message depuis un build release (W5).

---

## Fichiers examinés

- `lib/screens/` : `rappel_screen`, `search_screen`, `categories_screen`, `rappel_details_page`, `mes_alertes_screen`, `alertes_screen`, `favorites_screen`, `follow_rappels_screen`, `barcode_scanner`, `about_screen`, `contact_screen`, `onboarding_screen`, `home_screen`, `main_screen`
- `lib/widgets/` : `rappel_card`, `filter_panel`, `state_message`, `content_width`, `scan_result_view`, `offline_empty_state`, `offline_image`, `shimmer_loading`, `sync_status_bar`, `app_menu`, `pull_to_refresh`, `home/*`
- `lib/design/` : thème, typographie, couleurs, espacements, risque, composants
- `lib/models/rappel.dart`, `lib/utils/constants.dart`, `lib/utils/image_utils.dart`, `lib/main.dart`
- Manifeste Android source et fusionné ; contexte, résumés et revue de code de la phase 9 ; contexte et contrat UI de la phase 10

Audit de registre : sans objet (projet Flutter, pas de `components.json`).
