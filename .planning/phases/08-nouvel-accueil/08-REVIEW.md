---
phase: 08-nouvel-accueil
reviewed: 2026-12-07T00:00:00Z
depth: standard
diff_base: 765d47a
files_reviewed: 38
files_reviewed_list:
  - lib/design/widgets/section_header.dart
  - lib/providers/follow_summary_provider.dart
  - lib/providers/navigation_provider.dart
  - lib/providers/notifications_provider.dart
  - lib/providers/read_status_provider.dart
  - lib/providers/subscription_provider.dart
  - lib/screens/alertes_screen.dart
  - lib/screens/follow_rappels_screen.dart
  - lib/screens/home_screen.dart
  - lib/screens/main_screen.dart
  - lib/screens/mes_alertes_screen.dart
  - lib/services/notification_service_mobile.dart
  - lib/services/notification_service_web.dart
  - lib/services/read_status_service.dart
  - lib/widgets/app_menu.dart
  - lib/widgets/home/categories_row.dart
  - lib/widgets/home/category_icons.dart
  - lib/widgets/home/follow_summary_section.dart
  - lib/widgets/home/home_header_delegate.dart
  - lib/widgets/home/latest_alert_card.dart
  - lib/widgets/home/notifications_card.dart
  - test/design/section_header_wrap_test.dart
  - test/follow_rappels_screen_test.dart
  - test/follow_summary_provider_test.dart
  - test/helpers/fake_notifications.dart
  - test/helpers/main_screen_harness.dart
  - test/helpers/subscription_seed.dart
  - test/home_blocks_test.dart
  - test/home_follow_summary_test.dart
  - test/home_header_test.dart
  - test/home_integration_test.dart
  - test/home_navigation_test.dart
  - test/home_offline_test.dart
  - test/home_screen_loading_test.dart
  - test/home_screen_states_test.dart
  - test/main_navigation_test.dart
  - test/notifications_toggle_test.dart
  - test/read_status_provider_test.dart
findings:
  critical: 1
  warning: 3
  info: 5
  total: 9
status: issues_found
---

# Phase 8 : revue de code

**Statut :** issues_found

## Synthèse

Les 21 fichiers `lib` du périmètre ont été examinés (fichiers complets, ou diff pour les services de notification). Côté tests, seuls `home_screen_states_test`, `home_integration_test`, `follow_rappels_screen_test`, `fake_notifications` et `main_screen_harness` ont été lus ; les autres n'ont été que balayés par recherche de motifs. `flutter test` et `flutter analyze` n'ont pas été relancés.

Le point bloquant est l'identifiant « lu / non lu », antérieur à la phase, sur lequel reposent désormais les compteurs de suivi (D-08). Les trois avertissements concernent les cas d'échec.

Exclus car déjà suivis : sensibilité aux accents de `matchesSubscriptions`, plafond de 100 résultats par suivi.

## Critical Issues

### CR-01 (BLOCKER) : un nouveau rappel est compté comme lu s'il porte le même libellé qu'un rappel déjà lu

**File:** `lib/services/read_status_service.dart:14-19` (utilisé par `lib/providers/follow_summary_provider.dart:108-112`, `lib/screens/follow_rappels_screen.dart:51-54`, `lib/screens/home_screen.dart:90`)

**Issue:** `getRappelId` retient `reference_fiche ?? libelle ?? numero_fiche`. `reference_fiche` n'existe pas dans l'API v2 (voir l'en-tête de `lib/models/rappel.dart`) et `Rappel.toJson()` renseigne toujours `libelle`. L'identifiant est donc le libellé, qui n'est pas unique. Vérifié sur l'API publique pour les publications depuis le 01/01/2025 : « plats cuisinés et snacking » 44 fiches, « merguez » 15, « filet de maquereau » 12.

Conséquence : après avoir ouvert une fiche « merguez », tout nouveau rappel « merguez », même d'une autre marque, n'est pas compté. La ligne de suivi peut afficher 0, la carte apparaît comme lue et le badge d'accueil ne le compte pas. La logique date d'avant la phase, mais la phase en fait la définition d'une « nouveauté ».

**Fix:** utiliser un identifiant unique par fiche.
```dart
static String getRappelId(dynamic rappel) {
  return rappel['numero_fiche']?.toString() ??
      rappel['reference_fiche']?.toString() ??
      rappel['libelle']?.toString() ??
      '';
}
```
Les marques « lu » existantes (des libellés) ne correspondront plus : les rappels concernés réapparaîtront non lus une fois, ce qui est le sens sûr. Ajouter un test avec deux fiches de même libellé et de numéros différents, et adapter les tests qui supposent l'identifiant par libellé.

## Warnings

### WR-01 (WARNING) : `ref` utilisé après fermeture de la liste d'un suivi

**File:** `lib/screens/follow_rappels_screen.dart:34-42`

**Issue:** `refresh()` attend `sync(force: true)` puis appelle `ref.invalidate` et `ref.read` sans vérifier que l'écran est encore monté. Si l'utilisateur revient en arrière pendant la synchronisation, Riverpod 3 lève `StateError` (« Using "ref" when a widget is about to or has been unmounted »). `ref.invalidate` est hors du `try`, l'erreur n'est donc pas interceptée. `HomeScreen._refreshAll` fait ce contrôle, pas cet écran.

**Fix:**
```dart
await ref.read(syncControllerProvider.notifier).sync(force: true);
if (!context.mounted) return;
ref.invalidate(followRappelsProvider(follow));
```

### WR-02 (WARNING) : un échec réseau affiche « Aucune alerte disponible. » et peut effacer les cartes

**File:** `lib/screens/home_screen.dart:82-105` (cause : `lib/services/rappel_service.dart:264-304`)

**Issue:** `fetchLatestRappels` intercepte toutes les erreurs et les statuts non 200, puis renvoie `[]`. Avec une base locale vide, une panne de l'API s'affiche comme une absence d'alerte ; le message « Impossible de charger les alertes. » prévu par l'UI-SPEC n'est jamais atteint pour une panne réseau (le test d'erreur doit corrompre `read_rappels` pour le provoquer). Lors d'une actualisation, ce `[]` remplace aussi les cartes déjà affichées, contrairement au commentaire de la ligne 69. De même, une exception remplace les cartes par le message d'erreur.

**Fix:** faire propager l'échec quand aucune donnée de repli n'existe (`rethrow` ou exception après un repli local vide), et adapter `test/offline_fallback_test.dart` si nécessaire. Dans `_buildLatestSection`, tester `_latestError != null && _latestRappels.isEmpty` pour conserver les cartes.

### WR-03 (WARNING) : après un rechargement en échec, les anciens compteurs restent affichés sans mention

**File:** `lib/providers/follow_summary_provider.dart:122-130`, `lib/screens/follow_rappels_screen.dart:46-72`

**Issue:** après `invalidate`, un `AsyncError` conserve la valeur précédente. Le test `r.hasValue` passant en premier, `error` reste `false` : le compteur (par exemple 0) et la liste sont présentés comme à jour. Ce cas se produit quand l'API échoue et que la base locale ne peut pas servir de repli (vide ou illisible).

**Fix:** garder le compte mais signaler l'échec.
```dart
lines.add(FollowSummaryLine(
  // ...
  unread: countUnread(r.value!.rappels, readAsync.value!),
  error: r.hasError && !r.isLoading,
));
```
La mention « Compteurs indisponibles » s'affiche alors via `anyError` (prévoir un texte du type « non actualisés »). Afficher un avertissement équivalent sur la liste.

## Info

### IN-01 : une marque contenant `"` ou `\` ne correspond jamais

**File:** `lib/providers/follow_summary_provider.dart:35-39` (cause : `lib/services/rappel_service.dart:203`)

**Issue:** ces caractères sont retirés de la requête API mais pas du filtre client : le suivi peut rester à 0.
**Fix:** nettoyer la marque à la saisie, dans `SubscriptionService.addBrand`.

### IN-02 : table des icônes de catégorie en double

**File:** `lib/widgets/home/category_icons.dart:4-16`

**Issue:** elle recopie `AppConstants.categoryIcons` ; les deux peuvent diverger.
**Fix:** ne garder qu'une source.

### IN-03 : replis jamais atteints

**File:** `lib/widgets/home/latest_alert_card.dart:36-40`

**Issue:** le rappel est normalisé, `libelle` est toujours présent ; `libelle_produit`, `nom_marque` et « Produit sans nom » viennent de l'ancien format.
**Fix:** supprimer ces replis ou les justifier.

### IN-04 : le menu estompé reste atteignable au clavier

**File:** `lib/widgets/home/home_header_delegate.dart:137-148`

**Issue:** `IgnorePointer` et `ExcludeSemantics` ne retirent pas le focus.
**Fix:** ajouter `ExcludeFocus(excluding: faded, ...)`, présent en permanence dans l'arbre.

### IN-05 : état initial des notifications possiblement faux (non reproduit)

**File:** `lib/providers/notifications_provider.dart:46-60`

**Issue:** `optedIn` est chargé de façon asynchrone par OneSignal (`lifecycleInit`) et vaut `null`, donc `false`, avant la réponse. Le provider le lit une seule fois ; l'observateur ne signale que les changements. Une course est possible au démarrage.
**Fix:** relire `isSubscribed()` au retour au premier plan ou à l'ouverture de l'onglet Alertes.

---

_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
