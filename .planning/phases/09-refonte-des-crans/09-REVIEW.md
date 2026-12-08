---
phase: 09-refonte-des-crans
reviewed: 2026-12-08T00:00:00Z
depth: standard
diff_base: 869d625
files_reviewed: 25
files_reviewed_list:
  - lib/design/widgets/app_button.dart
  - lib/design/widgets/section_header.dart
  - lib/providers/favorites_provider.dart
  - lib/screens/about_screen.dart
  - lib/screens/alertes_screen.dart
  - lib/screens/barcode_scanner.dart
  - lib/screens/categories_screen.dart
  - lib/screens/contact_screen.dart
  - lib/screens/favorites_screen.dart
  - lib/screens/follow_rappels_screen.dart
  - lib/screens/home_screen.dart
  - lib/screens/mes_alertes_screen.dart
  - lib/screens/onboarding_screen.dart
  - lib/screens/rappel_details_page.dart
  - lib/screens/rappel_screen.dart
  - lib/screens/search_screen.dart
  - lib/widgets/content_width.dart
  - lib/widgets/filter_panel.dart
  - lib/widgets/offline_empty_state.dart
  - lib/widgets/rappel_card.dart
  - lib/widgets/scan_result_view.dart
  - lib/widgets/shimmer_loading.dart
  - lib/widgets/state_message.dart
  - lib/widgets/home/home_header_delegate.dart
  - lib/widgets/home/latest_alert_card.dart
findings:
  critical: 1
  warning: 8
  info: 4
  total: 13
status: issues_found
---

# Phase 9 : rapport de revue de code

**Profondeur :** standard
**Fichiers revus :** 25 (lib/)
**Statut :** issues_found

## Résumé

Je n'ai pas trouvé de défaut bloquant introduit par la refonte elle-même. Le défaut bloquant (CR-01) est antérieur à la phase, mais il se trouve dans un écran refondu. La plupart des avertissements sont eux aussi antérieurs ; chaque constat indique son origine.

Tous les constats viennent de la lecture du code (et, pour le réessai automatique, des sources de Riverpod). Rien n'a été exécuté : ni `flutter analyze`, ni `flutter test`, pour ne pas régénérer les fichiers non commités du dépôt. Les fichiers de test de la phase (périmètre secondaire) n'ont pas été revus.

Points demandés :

| Point | Verdict |
|---|---|
| deferred-items : « autres rappels trouvés » hors ligne | Confirmé (WR-07) |
| deferred-items : `setState` sans `mounted` dans le contact | Confirmé (WR-06) |
| Réessai automatique de `alertesRappelsProvider` | Confirmé, l'erreur est bien retardée (WR-01) |

## Problèmes bloquants

### CR-01 : liste vide alors que des résultats sont annoncés, après filtrage depuis une page 2 ou plus

**Fichier :** `lib/screens/rappel_screen.dart:93-103, 188-201, 298-316`
**Origine :** antérieur à la phase.
**Problème :** `_currentPage` n'est jamais remis à 0. Si l'on est en page 2 ou plus et que l'on tape une recherche donnant 10 résultats ou moins (`pageSize = 10`), `_paginatedRappels` renvoie `[]`. L'écran affiche « 3 résultats » au-dessus d'une liste vide, et la pagination est masquée (`filtered.length > _pageSize` est faux). Sur une application de rappels, l'utilisateur peut croire que son produit n'est pas listé. Un rechargement qui réduit la liste produit le même effet.
**Correctif :**
```dart
onChanged: (value) => setState(() {
  _searchQuery = value;
  _currentPage = 0;
}),
// idem dans le bouton « Effacer » et les puces de tri.

// Filet de sécurité, après le calcul de `filtered` :
final lastPage = filtered.isEmpty ? 0 : (filtered.length - 1) ~/ _pageSize;
if (_currentPage > lastPage) _currentPage = lastPage;
```

## Avertissements

### WR-01 : le Fil garde le squelette de chargement longtemps avant d'afficher l'erreur

**Fichier :** `lib/providers/mes_alertes_provider.dart:27` (affiché par `lib/screens/mes_alertes_screen.dart:95-113`)
**Origine :** antérieur ; le nouvel état d'erreur de la phase en dépend.
**Problème :** `alertesRappelsProvider` n'a pas de paramètre `retry`. Riverpod réessaie donc jusqu'à 10 fois (de 200 ms à 6,4 s, environ 38 s d'attente cumulée). Pendant ce temps l'état est un `AsyncLoading`, et `when` affiche le squelette. Avec le délai HTTP de 15 s par tentative, le pire cas dépasse 3 minutes. Le cas se produit quand la requête échoue et que la base locale est vide ou illisible. Le tirer-pour-actualiser, qui attend `.future`, reste lui aussi en cours. `favoritesProvider`, `subscriptionProvider` et `followRappelsProvider` désactivent déjà ce réessai.
**Correctif :**
```dart
final alertesRappelsProvider = FutureProvider<List<Rappel>>((ref) async {
  // ...
}, retry: (_, __) => null);
```
Les voies de relance existent déjà (« Réessayer », tirer-pour-actualiser, synchro réussie).

### WR-02 : erreur non interceptée au tirer-pour-actualiser du Fil

**Fichier :** `lib/screens/mes_alertes_screen.dart:139-144`
**Origine :** antérieur.
**Problème :** `ref.refresh(alertesRappelsProvider.future)` lève une exception si la requête échoue sans repli local. `Future.wait` la propage à `RefreshIndicator`, qui ne la traite pas. `follow_rappels_screen.dart:40-44` l'intercepte, pas cet écran.
**Correctif :**
```dart
try {
  await Future.wait([...]);
} catch (_) {
  // L'erreur est affichée par l'état du provider.
}
```

### WR-03 : le réessai automatique de la liste peut afficher « tous les rappels » sous un titre de catégorie

**Fichier :** `lib/providers/rappel_provider.dart:26-43, 105-106` (hors périmètre, appelé par `lib/screens/rappel_screen.dart`)
**Origine :** antérieur. Déduit de la lecture, non reproduit.
**Problème :** à la première ouverture, `build()` charge `all` pendant que l'écran appelle `refresh(categoryKey)`. `build()` renvoie alors la demande la plus récente. Si elle échoue (pas de cache, pas de base locale), `build()` échoue et Riverpod le relance. La relance remet `_latest = null` et charge `all`. L'erreur de l'écran est remplacée par le squelette puis, si le réseau revient, par les rappels de toutes les catégories sous le titre de la catégorie choisie.
**Correctif :** ajouter `retry: (_, __) => null` à `rappelServiceProvider`, et un test « les deux requêtes échouent, puis le réseau revient ».

### WR-04 : l'état d'erreur de la recherche peut rester bloqué

**Fichier :** `lib/screens/search_screen.dart:480-486, 556, 697`
**Origine :** antérieur (le bouton a été restylé).
**Problème :** deux cas.
- Après une erreur, le bouton « Effacer » ne remet pas `_errorMessage` à `null` : l'écran d'erreur reste affiché.
- « Réessayer » appelle `_performSearch(_searchController.text)`, qui sort immédiatement si le texte est vide. C'est le cas après l'effacement, ou après une recherche lancée par les seuls filtres : le bouton ne fait rien.

**Correctif :**
```dart
// Bouton « Effacer », dans le setState :
_errorMessage = null;

// _buildErrorState (gère aussi la recherche par filtres seuls) :
onAction: _applyFiltersAndSearch,
```

### WR-05 : le scanner peut fermer deux écrans pour une seule lecture

**Fichier :** `lib/screens/barcode_scanner.dart:146-152`
**Origine :** antérieur (bloc réindenté par la phase). Non reproduit sur appareil.
**Problème :** `onDetect` appelle `Navigator.pop` à chaque détection. Le scanner continue d'émettre pendant la transition de fermeture. Un second appel retire alors la route du dessous, c'est-à-dire la page de vérification, et le résultat est perdu.
**Correctif :**
```dart
builder: (context) {
  var handled = false;
  // ...
  onDetect: (capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (handled || code == null) return;
    handled = true;
    Navigator.pop(context, code);
  },
```
Déclarer `handled` hors du `builder` de la route pour qu'il survive à une reconstruction.

### WR-06 : `setState` après un envoi sans vérifier `mounted`

**Fichier :** `lib/screens/contact_screen.dart`, `_sendMessage` (les trois `setState` après `await http.post`)
**Origine :** antérieur, listé dans `deferred-items.md`.
**Problème :** quitter l'écran pendant l'envoi (jusqu'à 10 s) provoque « setState() called after dispose() ». Le `setState` du `catch` lève à son tour, et l'erreur reste non interceptée. En cas de succès, les contrôleurs libérés seraient aussi utilisés.
**Correctif :** ajouter `if (!mounted) return;` juste après l'`await`, et en tête du `catch`.

### WR-07 : nombre d'« autres rappels » faux pour les résultats locaux

**Fichier :** `lib/widgets/scan_result_view.dart:97-107` ; `lib/services/scan_lookup_service.dart:49-55, 90-96`
**Origine :** antérieur, listé dans `deferred-items.md`.
**Problème :** pour les résultats locaux, tous les rappels sont affichés et `totalCount` vaut leur nombre. Au-delà de 5, la ligne annonce des rappels « autres » qui sont déjà à l'écran. Cela concerne le mode hors ligne et le repli local après une réponse 200 vide.
**Correctif :**
```dart
final hidden = result.totalCount - result.recalls.length;
if (hidden > 0) ... Text('$hidden autres rappels trouvés.')
```

### WR-08 : suppression de favoris et écran fermé pendant l'écriture

**Fichier :** `lib/screens/favorites_screen.dart:25-27, 61-66`
**Origine :** `_removeFavorite` est antérieur ; `_removeAll` a été réécrit par la phase.
**Problème :** `_removeFavorite` utilise `ref` après un `await` sans vérifier `mounted`, ce qui lève une exception si l'écran est fermé. `_removeAll` vérifie `mounted`, mais saute alors l'invalidation : `favoritesProvider`, non `autoDispose`, garde les favoris supprimés en mémoire. La fenêtre est courte.
**Correctif :** capturer le conteneur avant le premier `await`, puis invalider sans condition.
```dart
final container = ProviderScope.containerOf(context, listen: false);
await FavoritesService.removeFavorite(id);
container.invalidate(favoritesProvider);
```

## Informations

### IN-01 : consignes de sécurité et risques découpés sur les virgules

**Fichier :** `lib/screens/rappel_details_page.dart:501-502, 551`
**Problème :** antérieur. `split(RegExp(r'[|,]'))` coupe une phrase contenant une virgule en plusieurs consignes, chacune avec sa coche dans la nouvelle présentation.
**Correctif :** découper sur `|` seulement, après vérification du format réel de l'API.

### IN-02 : import circulaire et constante dupliquée

**Fichier :** `lib/widgets/rappel_card.dart:7`, `lib/widgets/home/latest_alert_card.dart:5`, `lib/widgets/content_width.dart:4`
**Problème :** `rappel_card` et `latest_alert_card` s'importent mutuellement (`kLatestAlertThumbSize`, `kNewAlertDays`). `kContentMaxWidth` et `kHomeMaxContentWidth` valent tous deux 640.
**Correctif :** déplacer les constantes de la carte dans `rappel_card.dart` et n'avoir qu'une constante de largeur.

### IN-03 : changements de comportement dans une phase « présentation uniquement »

**Fichier :** `lib/screens/rappel_details_page.dart:440-444`, `lib/screens/rappel_screen.dart:269`
**Problème :** le partage de la barre du bas produit désormais le texte de `_shareRappel` (avec sujet et risque). Le « Rafraîchir » de l'état vide force maintenant le rechargement. Les deux paraissent bénéfiques.
**Correctif :** les consigner dans le SUMMARY s'ils sont voulus.

### IN-04 : réponses de recherche et de suggestions non ordonnées

**Fichier :** `lib/screens/search_screen.dart:174-185, 293-318`
**Problème :** antérieur. `_performSearch` n'annule pas `_debounce`, donc la liste de suggestions peut réapparaître sur les résultats. Aucune garde n'empêche une réponse ancienne d'écraser une plus récente.
**Correctif :** annuler `_debounce` au lancement et ajouter un compteur de génération, comme `_loadGeneration` dans `home_screen.dart`.

---

_Revue : 2026-12-08_
_Relecteur : Claude (gsd-code-reviewer)_
_Profondeur : standard_
