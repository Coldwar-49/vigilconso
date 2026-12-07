# Phase 8 : Nouvel accueil - Pattern Map

**Mapped:** 2026-12-07
**Fichiers analysés :** 28 (16 nouveaux, 12 modifiés, tests compris)
**Analogues trouvés :** voir le tableau ; 2 mécanismes sans analogue (en-tête épinglé, pont `ValueNotifier` vers provider)

`08-UI-SPEC.md` fait foi pour les textes, dimensions et états. Les extraits ci-dessous donnent la structure à reprendre, pas les libellés (l'accueil actuel écrit certains textes sans accents : « Dernieres alertes », « Bebe », « Rafraichir »).

## File Classification

| Fichier | N/M | Rôle | Flux | Analogue le plus proche | Qualité |
|---|---|---|---|---|---|
| `lib/providers/follow_summary_provider.dart` | N | provider | request-response | `lib/providers/mes_alertes_provider.dart` | exact |
| `lib/providers/read_status_provider.dart` | N | provider | event-driven | `lib/providers/mes_alertes_provider.dart` | role |
| `lib/providers/navigation_provider.dart` | N | store | event-driven | `SyncSuccessTick` / `FilSourceNotifier` | role |
| `lib/providers/notifications_provider.dart` | N | provider | event-driven | `lib/providers/connectivity_provider.dart` + `subscription_provider.dart` | role |
| `lib/screens/follow_rappels_screen.dart` | N | screen | request-response | `lib/screens/mes_alertes_screen.dart` | exact |
| `lib/widgets/home/home_header_delegate.dart` | N | component | request-response | `home_screen.dart` `_buildHeader` | partiel |
| `lib/widgets/home/follow_summary_section.dart` | N | component | request-response | `alertes_screen.dart` (`.when`) + `AppCard` | partiel |
| `lib/widgets/home/latest_alert_card.dart` | N | component | transform | `lib/widgets/rappel_card.dart` | exact |
| `lib/widgets/home/categories_row.dart` | N | component | request-response | `home_screen.dart` `_buildCategoriesSection` | exact |
| `lib/widgets/home/notifications_card.dart` | N | component | event-driven | `home_screen.dart` `_buildNewsletterCard` | exact |
| `lib/screens/home_screen.dart` | M | screen | request-response | lui-même | exact |
| `lib/screens/main_screen.dart` | M | screen | event-driven | lui-même | exact |
| `lib/screens/alertes_screen.dart` | M | screen | CRUD | lui-même | exact |
| `lib/screens/mes_alertes_screen.dart` | M | screen | request-response | lui-même | exact |
| `lib/services/read_status_service.dart` | M | service | file-I/O | `lib/services/alerts_notifier.dart` (`ValueNotifier`) | role |
| `lib/services/notification_service_mobile.dart` / `_web.dart` | M | service | event-driven | eux-mêmes | exact |
| `lib/widgets/app_menu.dart` | M | component | request-response | lui-même | exact |
| `lib/design/widgets/section_header.dart` | M | component | transform | lui-même | exact |
| `test/follow_summary_provider_test.dart` | N | test | request-response | `test/mes_alertes_provider_test.dart` | exact |
| `test/home_header_test.dart` | N | test | request-response | `test/home_screen_states_test.dart` + `offline_first_launch_test.dart` | role |
| `test/home_follow_summary_test.dart` | N | test | request-response | `test/home_offline_test.dart` | role |
| `test/home_navigation_test.dart` | N | test | event-driven | `test/offline_first_launch_test.dart` | exact |
| `test/notifications_toggle_test.dart` | N | test | event-driven | `test/offline_first_launch_test.dart` + `helpers/offline_overrides.dart` | role |
| `test/helpers/` (faux notifications, amorçage des abonnements) | N | test utility | - | `test/helpers/offline_overrides.dart` | exact |
| `test/home_offline_test.dart`, `home_screen_states_test.dart`, `home_screen_loading_test.dart` | M | test | - | eux-mêmes | exact |

## Pattern Assignments

Convention d'imports partout : `package:vigiconso/...` (le paquet s'appelle `vigiconso`), composants via `package:vigiconso/design/design.dart`. Commentaires en français.

### `lib/providers/follow_summary_provider.dart`

**Analogue :** `lib/providers/mes_alertes_provider.dart`

Imports (lignes 5-10) :
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/subscription_service.dart';
```

Requête (lignes 26-37) et filtre (lignes 44-52) :
```dart
final alertesRappelsProvider = FutureProvider<List<Rappel>>((ref) async {
  final subs = await ref.watch(subscriptionProvider.future);
  final results = await RappelService.fetchSubscribedRappels(
    brands: subs.brands,
    categories: subs.categories,
    local: ref.read(localRappelStoreProvider),
    onSource: (fromLocal) =>
        ref.read(filFromLocalProvider.notifier).set(fromLocal),   // NE PAS reprendre
  );
  return results.map(Rappel.fromJson).toList();
});
...
.where((r) => SubscriptionService.matchesSubscriptions(
      r.marqueProduit,
      r.categorieProduit ?? '',
      subs?.brands ?? const [],
      subs?.categories ?? const [],
    ))
```

Écarts : `FutureProvider.autoDispose.family` avec `retry: (_, __) => null` (code complet dans RESEARCH, Pattern 2). Erreur et repli : `fetchSubscribedRappels` (`rappel_service.dart` l. 213-260) bascule sur drift avec `onSource(true)`, ou relance l'exception si la base est vide.

### `lib/providers/read_status_provider.dart` + `lib/services/read_status_service.dart`

Écriture actuelle (`read_status_service.dart` l. 25-33) ; ajouter le signal après `setStringList`, donc pas sur le retour anticipé :
```dart
static Future<void> markAsRead(String id) async {
  if (id.isEmpty) return;
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getStringList(_readKey) ?? [];
  final readSet = Set<String>.from(raw);
  if (readSet.contains(id)) return;
  readSet.add(id);
  await prefs.setStringList(_readKey, readSet.toList());
}
```

Forme du notifier global (`alerts_notifier.dart` l. 1-5) :
```dart
import 'package:flutter/foundation.dart';
final ValueNotifier<int> newAlertsNotifier = ValueNotifier(0);
```
Le provider : RESEARCH, Pattern 3. Ne pas changer `getRappelId` (l. 10-15).

### `lib/providers/navigation_provider.dart`

**Analogue :** `sync_provider.dart` l. 25-35 (et `mes_alertes_provider.dart` l. 13-23)
```dart
class SyncSuccessTick extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final syncSuccessTickProvider =
    NotifierProvider<SyncSuccessTick, int>(SyncSuccessTick.new);
```
État `(tab, alertesSubTab, sequence)` à la place de `int`.

### `lib/providers/notifications_provider.dart`

**Analogue d'injection :** `connectivity_provider.dart` (abstraction, enveloppe, `Provider`, surchargeable en test)
```dart
abstract class ConnectivitySource {
  Future<List<ConnectivityResult>> current();
  Stream<List<ConnectivityResult>> changes();
}
class PlusConnectivitySource implements ConnectivitySource { ... }

final connectivitySourceProvider =
    Provider<ConnectivitySource>((ref) => PlusConnectivitySource());
```

Import conditionnel à utiliser (jamais le fichier `_mobile` directement) :
```dart
import 'package:vigiconso/services/subscribe_to_newsletter.dart' show NotificationService;
```

Logique à déplacer (`home_screen.dart` l. 622-638), y compris la gestion d'erreur qui conserve la valeur précédente :
```dart
setState(() => _isTogglingNotification = true);
try {
  final bool enabled;
  if (_notificationsEnabled) {
    await NotificationService.unsubscribe();
    enabled = false;
  } else {
    enabled = await NotificationService.subscribe();
  }
  if (mounted) setState(() => _notificationsEnabled = enabled);
} catch (e) {
  debugPrint('Bascule des notifications échouée : $e');
} finally {
  if (mounted) setState(() => _isTogglingNotification = false);
}
```

**Services** (`notification_service_mobile.dart` l. 8-18) : toute méthode ajoutée (observateur) commence par la garde `_supported` et a son équivalent vide dans `_web.dart`.
```dart
static bool get _supported => Platform.isAndroid || Platform.isIOS;

static bool isSubscribed() {
  if (!_supported) return false;
  return OneSignal.User.pushSubscription.optedIn ?? false;
}
```

### `lib/screens/follow_rappels_screen.dart`

**Analogue :** `lib/screens/mes_alertes_screen.dart`

Carte et ouverture de fiche (l. 38-52), avec `_readIds` remplacé par `readIdsProvider` :
```dart
final data = rappel.toJson();
final id = ReadStatusService.getRappelId(data);
return RappelCard(
  rappel: data,
  isRead: _readIds.contains(id),
  onTap: () { Navigator.push(context,
      MaterialPageRoute(builder: (_) => RappelDetailsPage(rappel: data))); },
);
```

Structure (l. 124-165) :
```dart
final content = alertesAsync.when(
  loading: () => ListView.builder(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    itemCount: 5,
    itemBuilder: (_, __) => const RappelCardShimmer(),
  ),
  error: (e, _) => Center(child: Text('Erreur : $e')),   // NE PAS reprendre : texte du contrat, jamais $e
  data: (rappels) => rappels.isEmpty
      ? CustomScrollView(slivers: [SliverFillRemaining(
          child: fromLocal ? const OfflineEmptyState() : _buildEmptyState(context))])
      : ListView.builder(physics: const AlwaysScrollableScrollPhysics(), ...),
);
return Column(children: [
  const SyncStatusBanner(),
  if (fromLocal) const OfflineLimitNotice(),
  Expanded(child: PullToRefresh(onRefresh: ..., child: content)),
]);
```
Différences : `fromLocal` vient du résultat du provider du suivi, pas de `filFromLocalProvider` ; les `ref.listen` des lignes 101-112 ne sont pas à copier tels quels (rechargement sur `syncSuccessTickProvider`). La page est empilée : il lui faut son propre `Scaffold` et `AppBar`.

### `lib/screens/mes_alertes_screen.dart` (modifié)

Remplacer la lecture unique des lignes 28-36 (`initState` + `getReadIds`) par `ref.watch(readIdsProvider)`. La ligne 34 fusionne avec les ids marqués localement : conserver ce marquage immédiat (l. 45) pour que le badge disparaisse sans attendre.

### `lib/widgets/home/home_header_delegate.dart`

Aucun `SliverPersistentHeader` dans le projet (RESEARCH, Pattern 1). Habillage à reprendre de `home_screen.dart` :

Dégradé et titre (l. 210-235) :
```dart
decoration: BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight,
    colors: [cs.primary, cs.secondary],
  ),
),
// Icon(Icons.shield, color: cs.onPrimary), 'VigilConso' en headlineMedium bold onPrimary,
// slogan en bodyLarge onPrimary alpha 0.9. Badge v1.1.0 (l. 228-232) supprimé.
```

Champ de recherche (l. 238-256) ; le suffixe devient l'icône de scan avec infobulle :
```dart
TextField(
  controller: _searchController,
  onSubmitted: _submitSearch,
  textInputAction: TextInputAction.search,
  style: tt.bodyLarge,
  decoration: InputDecoration(
    hintText: 'Rechercher un produit, une marque...',
    hintStyle: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
    prefixIcon: Icon(Icons.search, color: cs.onSurfaceVariant),
    suffixIcon: IconButton(...),
    filled: true,
    fillColor: cs.surface,
    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: AppSpacing.lg),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.pill), borderSide: BorderSide.none),
  ),
),
```
Actions : `_submitSearch` (l. 158-166, trim, vide ignoré, champ vidé) ; scan : `Navigator.push(context, MaterialPageRoute(builder: (_) => const BarcodeScannerPage()))` (l. 260).

### `lib/widgets/app_menu.dart` (modifié)

l. 31-33 : ajouter un paramètre de couleur optionnel et le passer à `iconColor`.
```dart
return PopupMenuButton<String>(
  icon: const Icon(Icons.more_vert),
  onSelected: (value) => _handleMenuSelection(context, value),
```
`const AppMenu()` est utilisé ailleurs : le paramètre doit rester facultatif.

### `lib/widgets/home/follow_summary_section.dart`

Pas de carte à lignes existante. Briques :
- `SectionHeader(title:, trailing:)` + `AppCard(padding: EdgeInsets.zero, margin: EdgeInsets.zero)` ; `Divider(height: 1)` entre lignes.
- Compteur : `AppBadge(label:)` (`app_badge.dart` l. 5-12, `background` / `foreground` facultatifs).
- Libellé d'une catégorie : `AppConstants.categories[key]` (comme `alertes_screen.dart` l. 127-131) ; une marque s'affiche telle quelle.
- Invitation : `AppButton(label:, icon:, onPressed:)`.
- États : `ref.watch(subscriptionProvider)` ; ne pas copier le `error: (e, _) => Text('Erreur : $e')` de `alertes_screen.dart` l. 70. Tester `hasValue` avant `isLoading`.
- Lecteur d'écran : `Semantics(label:, button: true, onTap:, excludeSemantics: true)` (ne pas utiliser `AppCard.semanticLabel`, qui n'exclut pas les enfants).

### `lib/widgets/home/latest_alert_card.dart`

**Analogue de mise en page :** `rappel_card.dart` l. 49-135 (`AppCard` > `Row` > vignette + `Expanded(Column)`), vignette à **gauche** ici.
```dart
ClipRRect(
  borderRadius: BorderRadius.circular(AppRadius.sm),
  child: SizedBox(
    width: 90, height: 90,   // 80 dans cette phase, en constante nommée
    child: imageUrl != null
        ? OfflineImage(imageUrl, fit: BoxFit.cover,
            errorBuilder: (ctx) => _imagePlaceholderSquare(cs))
        : _imagePlaceholderSquare(cs),
  ),
),
```
Substitut à icône seule (l. 178-186), à compléter d'un `semanticLabel` :
```dart
return Container(
  color: cs.surfaceContainerHighest,
  child: Center(child: Icon(Icons.warning_amber_rounded,
      size: 32, color: cs.onSurfaceVariant.withValues(alpha: 0.5))),
);
```
Données (`home_screen.dart` l. 400-420) : titre `libelle ?? libelle_produit ?? 'Produit sans nom'`, marque `marque_produit ?? nom_marque`, date `dd/MM/yyyy`, « NOUVEAU » si 7 jours au plus, URL par `ImageUtils.firstImageUrl(rappel['liens_vers_les_images'])`. Parser avec `RappelService.parseDate` (comme `rappel_card.dart` l. 38-47) et passer `Rappel.fromJson(m).toJson()` à la carte et à `RappelDetailsPage`.

### `lib/widgets/home/categories_row.dart`

**Analogue :** `home_screen.dart` l. 482-532.
```dart
GestureDetector(
  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
      RappelListScreen(categoryKey: categoryKey, categoryTitle: title))),
  child: Column(children: [
    Container(width: 64, height: 64,
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
      ),
      child: Icon(icon, size: 30, color: cs.primary)),
    const SizedBox(height: AppSpacing.sm),
    Text(title, style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w500)),
  ]),
)
```
Remplacer le `SizedBox(height: 100)` + `ListView` (l. 493-499) par `SingleChildScrollView(scrollDirection: Axis.horizontal)` + `Row`. `AppButton` « Toutes les categories » (l. 501-506) devient un lien discret (`TextButton` ou `AppButtonVariant.tertiary`) vers `CategoriesScreen`. `AppConstants.categoryIcons` contient des chaînes : les `IconData` sont dans `categories_screen.dart` l. 17-70.

### `lib/widgets/home/notifications_card.dart`

**Analogue :** `home_screen.dart` l. 587-618, branche désactivée seulement.
```dart
AppCard(
  padding: const EdgeInsets.all(AppSpacing.xl),
  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    Row(children: [
      Icon(Icons.notifications_active_outlined, color: cs.primary),
      const SizedBox(width: AppSpacing.sm),
      Text('Alertes instantanees', style: tt.titleLarge),   // envelopper dans Expanded (200 %)
    ]),
    ...
    AppButton(
      label: busy ? 'Activation...' : 'Activer les notifications',
      icon: Icons.notifications_active,
      loading: busy, expand: true, onPressed: toggle,
    ),
```

### `lib/screens/alertes_screen.dart` (modifié)

- Interrupteur : en tête du `ListView` de `data:` (l. 71-73), `AppCard` > `SwitchListTile` « Notifications des rappels », désactivé pendant la bascule. Aucun `SwitchListTile` existant dans le projet.
- Onglets : `DefaultTabController` (l. 152-171) remplacé par un `TabController` dans `_AlertesScreenState` (ajouter `SingleTickerProviderStateMixin`, `dispose`, passer `controller:` à `TabBar` et `TabBarView`, `ref.listen` sur la demande de navigation). Disposer comme le contrôleur de texte l. 22-26.
- L'interrupteur est dans le `data:` des abonnements : il disparaît si leur lecture échoue ou charge. À prévoir si D-07 doit rester garanti.

### `lib/screens/main_screen.dart` (modifié)

Remplacer `_currentIndex` (l. 21, 47, 53) par le provider ; conserver la logique l. 54-57 et le gate l. 36-44.
```dart
onDestinationSelected: (index) {
  if (index == 0) newAlertsNotifier.value = 0;
  setState(() => _currentIndex = index);
},
```
La remise à zéro du badge doit aussi s'appliquer à un changement d'onglet demandé par le provider vers 0, s'il en existe un.

### `lib/design/widgets/section_header.dart` (modifié)

l. 23-46 : `Semantics(header: true, child: Row([barre, gap, Expanded(titre), if (trailing != null) trailing!]))`. Ajouter le repli de `trailing` sous le titre selon la largeur et `textScaler`, sans changer le rendu normal. La garde `styleRules` s'applique aussi à ce dossier. Testé dans `test/design/widgets_test.dart`.

### `lib/screens/home_screen.dart` (modifié)

À **conserver** :

Chargement base locale puis API (l. 80-107) :
```dart
final local = ref.read(localRappelStoreProvider);
List<dynamic> results = const [];
try { results = await local.latest(limit: 5); } catch (_) { results = const []; }
if (results.isEmpty) {
  results = await RappelService.fetchLatestRappels(limit: 5, local: local);
}
if (mounted) {
  final unreadCount = await ReadStatusService.getUnreadCount(results);
  newAlertsNotifier.value = unreadCount;
  ...
}
// catch : _latestError = 'Impossible de charger les alertes.'
```
Sync forcée (l. 110-113) et rechargement (l. 174-177) :
```dart
ref.listen(syncControllerProvider.select((s) => s.lastSuccessAt), (prev, next) {
  if (next != null && next != prev) _loadLatestRappels();
});
```
Ce `listen` sur `lastSuccessAt` reste pour les dernières alertes (un test en dépend) ; les suivis utilisent `syncSuccessTickProvider`. Conserver aussi le bouton de retour en haut (l. 55-61, 168-170, 186-188), `SyncStatusBanner`, « Voir tous les rappels » (l. 375-381) et la classe `_AlertCardShimmer` (l. 642-697, nom inchangé).

`_AlertCardShimmer` utilise `_imageAspect` (l. 677), à supprimer : le redessiner au format de la carte horizontale. `_loadLatestRappels` repasse `_isLoadingLatest = true` à chaque appel (l. 81) : garder les cartes affichées pendant l'actualisation.

À **supprimer** : l. 24-28, 38-39, 44-48, 54, 63-78, 94-95, 103, 115-147, 205-274 (déplacé), 309-332, 344-373, 385-397, 533-583, 587-638 (déplacé), `AppBar` et `extendBodyBehindAppBar` (l. 179-185).

## Shared Patterns

### Garde anti-styles en dur
**Source :** `test/helpers/style_scan.dart` l. 14-38, appliquée récursivement à `lib/screens` et `lib/widgets` (donc `lib/widgets/home/`).
- Interdits : `fontSize:` littéral, `Color(0x...)`, `Colors.x` (sauf transparent, white, black), nombre non nul dans `EdgeInsets.*(...)`, `spacing` / `runSpacing` littéraux, `SizedBox(height|width: N)` sans autre argument, `Radius.circular(N)`, `Card(`, `ElevatedButton` / `FilledButton` / `OutlinedButton`, `*Chip(`.
- Tokens : `AppSpacing` (xxs 2, xs 4, sm 8, md 12, lg 16, xl 24, xxl 32, xxxl 48), `AppRadius` (xs 4, sm 8, md 12, lg 20, pill 999). Dimensions propres à l'accueil en constantes nommées.

### Hors ligne
**Source :** `lib/widgets/offline_empty_state.dart` (`kOfflineLimitText`, `OfflineLimitNotice`, `OfflineEmptyState`) et `SyncStatusBanner`. Ne jamais affirmer qu'aucun rappel n'existe quand la source est locale ou inconnue.

### Erreurs
Message fixe en français, jamais `$e` à l'écran ; `debugPrint` pour le détail. `if (mounted)` avant tout `setState` après une attente.

### Rafraîchissement
`PullToRefresh(onRefresh:, child:)` (`lib/widgets/pull_to_refresh.dart`) à la place du `RefreshIndicator` actuel (l. 189). Il n'expose pas `edgeOffset` : l'ajouter en paramètre facultatif si nécessaire.

### Tests

**Base** (`test/home_screen_states_test.dart` l. 28-53) :
```dart
final s = LocalRappelStore(newTestDatabase());
await s.replaceSnapshot(records: r, gtinsByRecallId: const {},
    syncedAtUtc: DateTime.utc(2026, 12, 1));
...
t.view.physicalSize = size;
t.view.devicePixelRatio = 1;
addTearDown(t.view.reset);
await t.pumpWidget(ProviderScope(
  overrides: offlineTestOverrides(store: store),
  child: const MaterialApp(home: HomeScreen()),
));
// réseau : http.runWithClient(() async {...}, () => MockClient(...));
// fin : await t.pumpWidget(const SizedBox()); await t.pump(const Duration(seconds: 20));
```

**Provider** (`test/mes_alertes_provider_test.dart` l. 15-19, 49-57) :
```dart
class _BrandSubsNotifier extends SubscriptionNotifier {
  @override
  Future<Subscriptions> build() async =>
      const Subscriptions(brands: ['nestlé'], categories: []);
}
final container = ProviderContainer(overrides: [subscriptionProvider.overrideWith(subs)]);
addTearDown(container.dispose);
```
Un provider `autoDispose` doit être maintenu par `container.listen` pendant le test.

**Faux injectable** (`test/helpers/offline_overrides.dart` l. 17-48, `FakeSyncController`) : sous-classe qui enregistre les appels ; type `Override` importé de `package:flutter_riverpod/misc.dart`. Son `sync()` n'incrémente pas `syncSuccessTickProvider` : le faire à la main dans les tests de rechargement des suivis.

**`MainScreen` et scanner** (`test/offline_first_launch_test.dart` l. 42-85) : mocks des canaux `flutter.baseflow.com/permissions/methods` et `dev.steenbakker.mobile_scanner/scanner/{method,event}`, à reprendre pour `home_header_test` et `home_navigation_test`.

**Thème, texte agrandi, 320 px** : `test/helpers/pump_themed.dart` (`pumpThemed(tester, child, brightness:, textScale:, width:)`) pour les blocs isolés ; il n'enveloppe pas de `ProviderScope`.

**Tests existants à adapter**
- `home_offline_test.dart` l. 79-93 (bandeau « 2 nouvelles alertes ») et l. 104 (`SingleChildScrollView` devient `CustomScrollView` ; la rangée de catégories est aussi un `SingleChildScrollView`).
- `home_screen_states_test.dart` l. 83 (erreur provoquée par `last_seen_alert_date`) et l. 49 (commentaire carrousel).
- `test/design/style_scan_home_test.dart` : continue de viser `home_screen.dart`.

## No Analog Found

| Élément | Rôle | Raison | Référence |
|---|---|---|---|
| `SliverPersistentHeader` épinglé (`home_header_delegate.dart`) | component | Aucun sliver d'en-tête dans `lib/` | RESEARCH, Pattern 1 |
| Pont `ValueNotifier` vers `ref.invalidateSelf` (`read_status_provider.dart`) | provider | Aucun provider n'écoute de source externe de cette façon | RESEARCH, Pattern 3 |
| `FutureProvider.autoDispose.family` | provider | Pas de famille existante repérée dans les providers lus | RESEARCH, Pattern 2 |
| `TabController` piloté de l'extérieur, `SwitchListTile`, `AnnotatedRegion` | screen | Absents de `lib/` | RESEARCH, Patterns 1 et 4 ; UI-SPEC |

## Metadata

**Périmètre :** `lib/{screens,providers,services,widgets,design,utils}`, `test/`, `test/helpers/`
**Date d'extraction :** 2026-12-07
