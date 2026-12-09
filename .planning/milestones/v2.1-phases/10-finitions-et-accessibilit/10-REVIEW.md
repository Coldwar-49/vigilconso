---
phase: 10-finitions-et-accessibilit
reviewed: 2026-12-08T18:35:58Z
depth: standard
diff_range: b0416f1..71ea5b6
files_reviewed: 43
files_reviewed_list:
  - android/app/src/main/AndroidManifest.xml
  - ios/Runner/Info.plist
  - lib/design/app_theme.dart
  - lib/design/app_typography.dart
  - lib/design/design.dart
  - lib/design/motion.dart
  - lib/design/widgets/app_badge.dart
  - lib/design/widgets/app_card.dart
  - lib/design/widgets/section_header.dart
  - lib/main.dart
  - lib/screens/about_screen.dart
  - lib/screens/alertes_screen.dart
  - lib/screens/barcode_scanner.dart
  - lib/screens/categories_screen.dart
  - lib/screens/contact_screen.dart
  - lib/screens/favorites_screen.dart
  - lib/screens/follow_rappels_screen.dart
  - lib/screens/home_screen.dart
  - lib/screens/main_screen.dart
  - lib/screens/mes_alertes_screen.dart
  - lib/screens/onboarding_screen.dart
  - lib/screens/rappel_details_page.dart
  - lib/screens/rappel_screen.dart
  - lib/screens/search_screen.dart
  - lib/utils/constants.dart
  - lib/utils/display_labels.dart
  - lib/widgets/filter_panel.dart
  - lib/widgets/first_launch_offline_view.dart
  - lib/widgets/home/categories_row.dart
  - lib/widgets/home/follow_summary_section.dart
  - lib/widgets/home/latest_alert_card.dart
  - lib/widgets/local_image_io.dart
  - lib/widgets/local_image_web.dart
  - lib/widgets/offline_empty_state.dart
  - lib/widgets/offline_image.dart
  - lib/widgets/product_search_bar.dart
  - lib/widgets/rappel_card.dart
  - lib/widgets/scan_result_view.dart
  - lib/widgets/shimmer_loading.dart
  - lib/widgets/state_fade.dart
  - lib/widgets/state_message.dart
  - lib/widgets/sync_status_bar.dart
  - pubspec.yaml
findings:
  critical: 0
  warning: 3
  info: 4
  total: 7
status: issues_found
---

# Phase 10 : rapport de revue de code

**Revue :** 2026-12-08
**Profondeur :** standard
**Fichiers :** 43
**Statut :** problèmes trouvés

## Résumé

Aucun défaut bloquant n'a été établi. Trois avertissements sont à corriger :

- une exception possible dans le nouveau fondu partagé (WR-01) ;
- une liste de recherche qui reste filtrée sans qu'aucune puce ne le dise (WR-02, défaut antérieur à la phase) ;
- le réglage iOS « Réduire les animations » qui n'est pas pris en compte à chaud (WR-03).

La revue est statique : aucune commande Flutter n'a été lancée et aucun défaut n'a été reproduit à l'exécution. WR-01 s'appuie sur la lecture du code d'`AnimatedSwitcher` du SDK installé (Flutter 3.47.6).

## Avertissements

### WR-01 : `StateFade` peut produire des clés en double lors de changements d'état rapprochés

**Fichier :** `lib/widgets/state_fade.dart:20-31`

**Problème :** le `transitionBuilder` par défaut d'`AnimatedSwitcher` donne à chaque transition une clé dérivée de la clé de l'enfant, ici `ValueKey(stateKey)`. Le SDK retire des enfants sortants ceux qui ont la même clé que l'enfant courant, mais ne dédoublonne pas les sortants entre eux. Avec la séquence A, B, A, B en moins de 200 ms, les deux anciens « A » sont encore présents dans le `Stack` avec la même clé. En mode debug, cela lève « Duplicate keys found ». En release, l'assertion est absente et la réconciliation des éléments n'est plus garantie.

Le déclenchement demande trois changements d'état en 200 ms. C'est rare, mais possible là où l'état suit la frappe : `data` / `empty` dans la liste des rappels, `data` / `idle` dans la recherche. Tous les écrans à états passent par ce widget.

**Correctif :** fournir un `transitionBuilder` sans clé. `AnimatedSwitcher` numérote alors lui-même chaque entrée. Le cœur des favoris (`rappel_details_page.dart:170`) procède déjà ainsi.

```dart
transitionBuilder: (child, animation) =>
    FadeTransition(opacity: animation, child: child),
```

Ajouter un test qui alterne `stateKey` a, b, a, b avec `pump(const Duration(milliseconds: 30))` et vérifie que `tester.takeException()` est nul.

### WR-02 : retirer le dernier filtre sans texte saisi laisse les résultats filtrés à l'écran

**Fichier :** `lib/screens/search_screen.dart:219` (puces : 333-362, réinitialisation : 261-268)

**Problème :** `_applyFiltersAndSearch` sort immédiatement si le champ est vide et qu'aucun filtre n'est actif. Après une recherche par filtres seuls, retirer la dernière puce fait disparaître la puce, mais `_filteredResults` reste inchangé. L'utilisateur voit par exemple « 2 / 50 résultats » sans aucun filtre affiché, et peut croire qu'il n'existe pas d'autres rappels. Le filtre retiré n'est pas non plus effacé des préférences : il revient à la prochaine ouverture. « Réinitialiser » avec un champ vide laisse lui aussi les anciens résultats.

Le défaut est antérieur à la phase. La phase a modifié cette fonction pour que les résultats d'une recherche par filtres seuls s'affichent correctement, et ce cas voisin reste ouvert.

**Correctif :**

```dart
if (query.isEmpty && !_activeFilters.hasActiveFilters) {
  final prefs = await SharedPreferences.getInstance();
  await prefs.remove(_activeFiltersKey);
  if (!mounted) return;
  setState(() {
    _allResults = [];
    _filteredResults = [];
    _hasSearched = false;
    _errorMessage = null;
  });
  return;
}
```

Appeler la même fonction depuis `onReset` quand le champ est vide.

### WR-03 : « Réduire les animations » (iOS) n'est pas observé quand il change

**Fichier :** `lib/design/motion.dart:10-12` (effets : `lib/widgets/shimmer_loading.dart:33-52`, `lib/screens/alertes_screen.dart:34-48`)

**Problème :** `View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion` est une lecture directe. Elle n'abonne pas le widget aux changements de la valeur, et `MediaQueryData` ne contient pas ce champ. Si l'utilisateur active le réglage pendant que l'application tourne, `didChangeDependencies` n'est pas rappelé. Le `TabController` d'Alertes, qui vit aussi longtemps que l'écran, conserve alors son animation, jusqu'à ce qu'une autre dépendance change. Les widgets reconstruits pour une autre raison appliquent la nouvelle valeur, les autres non.

**Correctif :** observer le réglage avec un `WidgetsBindingObserver` (`didChangeAccessibilityFeatures`) à la racine et l'exposer par un `InheritedWidget` que `reduceMotionOf` consulte. Une autre solution est d'ajouter cet observateur dans `_AlertesScreenState` et `_ShimmerLoadingState`.

## Informations

### IN-01 : la mention « hors ligne, 30 jours » de la recherche défile avec les résultats

**Fichier :** `lib/screens/search_screen.dart:662-664`

**Problème :** `OfflineLimitNotice` fait désormais partie de l'en-tête de liste. Après quelques cartes, plus rien ne rappelle que les résultats sont limités aux 30 derniers jours. Les trois autres écrans qui l'utilisent la gardent fixe.

**Suggestion :** la laisser fixe au-dessus de la liste, ou ne la faire défiler que si `largeTextOf(context)` est vrai.

### IN-02 : « Réessayer » ne montre aucune activité sur l'écran de suivi

**Fichier :** `lib/screens/follow_rappels_screen.dart:93`

**Problème :** pendant la synchronisation et le rechargement, l'état d'erreur reste identique et le bouton reste actif. Plusieurs appuis relancent plusieurs fois l'opération. L'accueil utilise `actionLoading` pour le même cas.

**Suggestion :** passer un indicateur à `actionLoading`, par exemple `async.isLoading` complété par un état local pendant la synchronisation.

### IN-03 : une photo en échec est tout de même annoncée « agrandir »

**Fichier :** `lib/screens/rappel_details_page.dart:347-351`

**Problème :** `excludeSemantics: true` masque le contenu de l'image. Le lecteur d'écran annonce « Photo du produit 1 sur 2, agrandir » même quand seule l'icône d'image indisponible est affichée.

**Suggestion :** donner à l'icône de repli le libellé « Image indisponible » et ne pas exclure la sémantique du repli.

### IN-04 : la localisation française n'est pas déclarée côté iOS

**Fichier :** `ios/Runner/Info.plist:5`

**Problème :** `flutter_localizations` est ajouté, mais `Info.plist` ne déclare pas `CFBundleLocalizations`. iOS peut continuer à considérer l'application comme anglaise (dialogues natifs, fiche de la boutique).

**Suggestion :**

```xml
<key>CFBundleLocalizations</key>
<array>
	<string>fr</string>
</array>
```

---

_Relecteur : Claude (gsd-code-reviewer)_
_Profondeur : standard_
