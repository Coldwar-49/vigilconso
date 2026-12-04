# Phase 3: Alertes Personnalisées - Pattern Map

**Mapped:** 2026-06-20
**Files analyzed:** 16 (6 new lib files, 4 modified lib files, 6 new test files)
**Analogs found:** 15 / 16

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `lib/models/subscriptions.dart` | model | transform | `lib/models/rappel.dart` | role-match |
| `lib/services/subscription_service.dart` | service | CRUD | `lib/services/favorites_service.dart` | exact |
| `lib/providers/subscription_provider.dart` | provider | CRUD | `lib/providers/favorites_provider.dart` | exact |
| `lib/providers/mes_alertes_provider.dart` | provider | transform | `lib/providers/rappel_provider.dart` | role-match |
| `lib/screens/alertes_screen.dart` | screen | CRUD | `lib/screens/favorites_screen.dart` | role-match |
| `lib/screens/mes_alertes_screen.dart` | screen | request-response | `lib/screens/rappel_screen.dart` | exact |
| `lib/widgets/cache_indicator.dart` | widget | transform | `lib/widgets/shimmer_loading.dart` | role-match |
| `lib/main.dart` (modify) | entry-point | event-driven | `lib/services/notification_service_mobile.dart` | partial |
| `lib/screens/rappel_details_page.dart` (modify) | screen | request-response | self | n/a |
| `lib/screens/rappel_list_screen.dart` (modify) | screen | request-response | `lib/screens/rappel_screen.dart` | exact |
| `lib/screens/main_screen.dart` (modify) | screen | request-response | self | n/a |
| `test/subscription_service_test.dart` | test | CRUD | `test/read_status_service_test.dart` | exact |
| `test/notification_filter_test.dart` | test | event-driven | `test/filter_logic_test.dart` | role-match |
| `test/mes_alertes_provider_test.dart` | test | transform | `test/favorites_provider_test.dart` | role-match |
| `test/alertes_screen_test.dart` | test | CRUD | `test/favorites_shimmer_test.dart` | exact |
| `test/mes_alertes_screen_test.dart` | test | request-response | `test/favorites_shimmer_test.dart` | role-match |
| `test/cache_indicator_test.dart` | test | transform | `test/rappel_details_widget_test.dart` | role-match |

---

## Pattern Assignments

### `lib/models/subscriptions.dart` (model, transform)

**Analog:** `lib/models/rappel.dart`

**Imports pattern** (lines 1-3 of rappel.dart — no external imports needed for model):
```dart
// No imports needed — pure Dart value object
// Pattern: const constructor + named required fields + copyWith
```

**Core model pattern** (rappel.dart lines 6-43 — constructor and field declarations):
```dart
class Rappel {
  final int id;
  final String libelle;
  final String marqueProduit;
  // ...
  const Rappel({
    required this.id,
    required this.libelle,
    required this.marqueProduit,
    this.categorieProduit,
    // ...
  });
```
Apply this pattern: declare final fields, use `const` constructor with required/optional named params, add `copyWith`, add computed `isEmpty` getter.

**No analog for copyWith** — use standard Dart pattern:
```dart
Subscriptions copyWith({List<String>? brands, List<String>? categories}) {
  return Subscriptions(
    brands: brands ?? this.brands,
    categories: categories ?? this.categories,
  );
}
bool get isEmpty => brands.isEmpty && categories.isEmpty;
```

---

### `lib/services/subscription_service.dart` (service, CRUD)

**Analog:** `lib/services/favorites_service.dart`

**Imports pattern** (favorites_service.dart lines 1-3):
```dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:synchronized/synchronized.dart';
```
Add for Phase 3:
```dart
import 'package:onesignal_flutter/onesignal_flutter.dart';
```

**Lock pattern** (favorites_service.dart lines 5-7):
```dart
class FavoritesService {
  static const String _key = 'favorites';
  static final _lock = Lock(); // Sérialise toutes les écritures — non-réentrant (Pitfall 6)
```
Apply this pattern: two keys (`subscription_brands`, `subscription_categories`), one shared `_lock`.

**Core CRUD pattern — read** (favorites_service.dart lines 9-15):
```dart
static Future<List<Map<String, dynamic>>> getFavorites() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_key);
  if (raw == null) return [];
  final List decoded = jsonDecode(raw);
  return decoded.cast<Map<String, dynamic>>();
}
```
Apply for `getBrands()` / `getCategories()` — return `List<String>` instead of `List<Map>`:
```dart
static Future<List<String>> getBrands() async {
  final prefs = await SharedPreferences.getInstance();
  return List<String>.from(
    jsonDecode(prefs.getString(_brandsKey) ?? '[]') as List,
  );
}
```

**Core CRUD pattern — write with lock** (favorites_service.dart lines 42-51):
```dart
static Future<void> addFavorite(Map<String, dynamic> rappel) async {
  await _lock.synchronized(() async {
    await _addFavoriteUnlocked(rappel);
  });
}
static Future<void> removeFavorite(String id) async {
  await _lock.synchronized(() async {
    await _removeFavoriteUnlocked(id);
  });
}
```
Copy this pattern for `addBrand`, `removeBrand`, `addCategory`, `removeCategory`. Add OneSignal Tags sync call (`_syncTagsUnlocked`) **inside** the lock block after the SharedPreferences write, wrapped in try/catch.

**Private unlocked helpers** (favorites_service.dart lines 54-104):
```dart
// ── Helpers privés non verrouillés ────────────────────────────────────────
// Appelés UNIQUEMENT depuis l'intérieur d'un bloc _lock.synchronized.
// NE PAS appeler _lock.synchronized() ici (Lock non-réentrant — Pitfall 6).

static Future<void> _removeFavoriteUnlocked(String id) async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_key) ?? '[]';
  final List<dynamic> favorites = jsonDecode(raw) as List<dynamic>;
  favorites.removeWhere((f) { ... });
  await prefs.setString(_key, jsonEncode(favorites));
}
```
Copy this pattern for `_syncTagsUnlocked` — call `OneSignal.User.addTagWithKey` with try/catch:
```dart
static Future<void> _syncTagsUnlocked(
    List<String>? brands, List<String>? categories) async {
  try {
    if (brands != null) {
      await OneSignal.User.addTagWithKey('subscribed_brands', brands.join(','));
    }
    if (categories != null) {
      await OneSignal.User.addTagWithKey('subscribed_categories', categories.join(','));
    }
  } catch (_) {
    // Tag sync failure is non-fatal
  }
}
```

**Idempotency pattern** (favorites_service.dart lines 78-89 — duplicate check):
```dart
final exists = favorites.any((f) {
  // ...
  return fId == id;
});
if (!exists) {
  favorites.add(rappel);
  await prefs.setString(_key, jsonEncode(favorites));
}
```
Apply for brand adds: `if (!brands.map((b) => b.toLowerCase()).contains(normalized))`.

---

### `lib/providers/subscription_provider.dart` (provider, CRUD)

**Analog:** `lib/providers/favorites_provider.dart`

**Imports pattern** (favorites_provider.dart lines 1-4):
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/services/favorites_service.dart';
```
Replace with:
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/services/subscription_service.dart';
```

**AsyncNotifier pattern** (favorites_provider.dart lines 10-23):
```dart
class FavoritesNotifier extends AsyncNotifier<List<Rappel>> {
  @override
  Future<List<Rappel>> build() async {
    final maps = await FavoritesService.getFavorites();
    return maps.map((m) => Rappel.fromJson(m)).toList();
  }

  Future<void> toggle(Map<String, dynamic> rappelMap) async {
    await FavoritesService.toggleFavorite(rappelMap);
    ref.invalidateSelf(); // re-calls build() to reflect updated favorites
  }
}
```
Apply pattern: `SubscriptionNotifier extends AsyncNotifier<Subscriptions>`. `build()` calls both `getBrands()` and `getCategories()`. Each mutation method calls service then `ref.invalidateSelf()`.

**Provider declaration** (favorites_provider.dart lines 25-26):
```dart
final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<Rappel>>(FavoritesNotifier.new);
```
Apply:
```dart
final subscriptionProvider =
    AsyncNotifierProvider<SubscriptionNotifier, Subscriptions>(SubscriptionNotifier.new);
```

---

### `lib/providers/mes_alertes_provider.dart` (provider, transform)

**Analog:** `lib/providers/rappel_provider.dart` (for `AsyncValue` typing) + derived `Provider` pattern from RESEARCH.md

**Imports pattern** (rappel_provider.dart lines 1-4):
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/services/rappel_service.dart';
```
Replace with:
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
```

**Derived `Provider` pattern** — NOT `AsyncNotifier`. Use synchronous `Provider<AsyncValue<List<Rappel>>>`:
```dart
final mesAlertesProvider = Provider<AsyncValue<List<Rappel>>>((ref) {
  final rappelsAsync = ref.watch(rappelServiceProvider);
  final subsAsync = ref.watch(subscriptionProvider);
  // propagate loading/error from either upstream
  if (rappelsAsync is AsyncLoading || subsAsync is AsyncLoading) {
    return const AsyncValue.loading();
  }
  if (rappelsAsync is AsyncError) return rappelsAsync;
  if (subsAsync is AsyncError) return subsAsync;
  // filter
  final rappels = rappelsAsync.value ?? [];
  final subs = subsAsync.value ?? const Subscriptions(brands: [], categories: []);
  if (subs.isEmpty) return const AsyncValue.data([]);
  final filtered = rappels.where((r) {
    final marque = r.marqueProduit.toLowerCase();
    final brandMatch = subs.brands.any((b) => marque.contains(b.toLowerCase()));
    final categorie = (r.categorieProduit ?? '').toLowerCase();
    final catMatch = subs.categories.any((c) => categorie.contains(c.toLowerCase()));
    return brandMatch || catMatch;
  }).toList();
  return AsyncValue.data(filtered);
});
```
Critical note: `rappelsAsync.value` accesses `List<Rappel>` directly (typed from `rappelServiceProvider`). No `.toJson()` needed — use `r.marqueProduit` (typed field).

---

### `lib/screens/alertes_screen.dart` (screen, CRUD)

**Analog:** `lib/screens/favorites_screen.dart`

**Imports pattern** (favorites_screen.dart lines 1-9):
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:vigiconso/providers/favorites_provider.dart';
import 'package:vigiconso/services/favorites_service.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
```
Replace with:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/utils/constants.dart';
```

**ConsumerStatefulWidget pattern** (favorites_screen.dart lines 10-15):
```dart
class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});
  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}
```
Apply same pattern for `AlertesScreen` / `_AlertesScreenState`.

**AsyncValue.when in build** (favorites_screen.dart lines 152-213):
```dart
final favoritesAsync = ref.watch(favoritesProvider);
// ...
body: favoritesAsync.when(
  loading: () => ListView.builder(
    itemCount: 4,
    itemBuilder: (_, __) => const RappelCardShimmer(),
  ),
  error: (e, _) => _buildEmptyState(cs),
  data: (favorites) { ... },
),
```
Apply: `ref.watch(subscriptionProvider)` + `.when(loading/error/data)`.

**SnackBar feedback pattern** (favorites_screen.dart lines 20-25):
```dart
if (mounted) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Retiré des favoris'),
      duration: Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
```
Copy for add/remove subscription feedback.

**Empty state pattern** (favorites_screen.dart lines 129-135):
```dart
Widget _buildEmptyState(ColorScheme cs) => Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
  Icon(Icons.favorite_border, size: 80, color: cs.surfaceContainerHighest),
  const SizedBox(height: 16),
  Text('Aucun favori pour le moment', style: TextStyle(fontSize: 18, color: cs.onSurfaceVariant)),
  const SizedBox(height: 8),
  Text('Ajoutez des rappels depuis leur page détail.', ...),
]));
```
Apply: use `Icons.notifications_none` + "Aucun abonnement" text.

**Dialog pattern for add action** — `showDialog` with `AlertDialog` + `TextField` + `FilledButton`:
```dart
showDialog(
  context: context,
  builder: (_) => AlertDialog(
    title: const Text('Suivre une marque'),
    content: TextField(controller: _controller, ...),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
      FilledButton(
        onPressed: () {
          ref.read(subscriptionProvider.notifier).addBrand(_controller.text);
          Navigator.pop(context);
        },
        child: const Text('Suivre'),
      ),
    ],
  ),
);
```

**Category multi-select pattern** — use `FilterChip` in a `Wrap`, iterating `AppConstants.categories`:
```dart
Wrap(
  spacing: 8,
  children: AppConstants.categories.entries
      .where((e) => e.key != 'all')
      .map((e) => FilterChip(
            label: Text(e.value),
            selected: subscribedCategories.contains(e.key),
            onSelected: (selected) {
              if (selected) {
                ref.read(subscriptionProvider.notifier).addCategory(e.key);
              } else {
                ref.read(subscriptionProvider.notifier).removeCategory(e.key);
              }
            },
          ))
      .toList(),
)
```

**Delete ListTile pattern** — from RESEARCH.md Pattern 7:
```dart
ListTile(
  title: Text(brand),
  trailing: IconButton(
    icon: const Icon(Icons.delete_outline),
    onPressed: () => ref.read(subscriptionProvider.notifier).removeBrand(brand),
  ),
)
```

---

### `lib/screens/mes_alertes_screen.dart` (screen, request-response)

**Analog:** `lib/screens/rappel_screen.dart` (`RappelListScreen`)

**Imports pattern** (rappel_screen.dart lines 1-12):
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
```
Replace with:
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
```

**ConsumerWidget pattern** — `MesAlertesScreen` is stateless (no sort/search/pagination needed for MVP):
```dart
class MesAlertesScreen extends ConsumerWidget {
  const MesAlertesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertesAsync = ref.watch(mesAlertesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Mes alertes')),
      body: alertesAsync.when(
        loading: () => ListView.builder(
          itemCount: 5,
          itemBuilder: (_, __) => const RappelCardShimmer(),
        ),
        error: (e, _) => Center(child: Text('Erreur : $e')),
        data: (rappels) => rappels.isEmpty
            ? const Center(child: Text('Aucun rappel pour vos abonnements'))
            : ListView.builder(
                itemCount: rappels.length,
                itemBuilder: (ctx, i) =>
                    _buildRappelCard(ctx, rappels[i].toJson()),
              ),
      ),
    );
  }
}
```

**Shimmer loading state** (rappel_screen.dart lines 432-438):
```dart
loading: () => ListView.builder(
  padding: const EdgeInsets.symmetric(vertical: 8),
  itemCount: 6,
  itemBuilder: (_, __) => const RappelCardShimmer(),
),
```

**Card navigation** (rappel_screen.dart lines 72-79):
```dart
void _openProductDetails(dynamic rappel) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => RappelDetailsPage(rappel: rappel),
    ),
  );
}
```
Call `rappel.toJson()` to pass `Map<String, dynamic>` to `RappelDetailsPage` (which still uses dynamic).

**Empty state pattern** (rappel_screen.dart lines 572-609):
```dart
Widget _buildEmptyState() {
  return Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: colorScheme.primaryContainer, shape: BoxShape.circle),
            child: Icon(Icons.search_off_rounded, size: 48, color: colorScheme.onPrimaryContainer),
          ),
          // ...
          Text('Aucun rappel trouvé', ...),
        ],
      ),
    ),
  );
}
```
Adapt: use `Icons.notifications_none` + "Aucun rappel pour vos abonnements. Ajoutez des marques ou catégories depuis Abonnements."

---

### `lib/widgets/cache_indicator.dart` (widget, transform)

**Analog:** `lib/widgets/shimmer_loading.dart` (for stateless widget pattern)

**Stateless widget pattern** (shimmer_loading.dart lines 67-91 — `ShimmerBox`):
```dart
class ShimmerBox extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const ShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 8,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade800 : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}
```
Apply pattern: `CacheIndicator` is a `StatelessWidget` with a `bool fromCache` constructor param. Use `Theme.of(context).colorScheme` for colors.

**Core widget body** (from RESEARCH.md Pattern 6 — cache banner):
```dart
class CacheIndicator extends StatelessWidget {
  final bool fromCache;
  const CacheIndicator({super.key, required this.fromCache});

  @override
  Widget build(BuildContext context) {
    if (!fromCache) return const SizedBox.shrink();
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: cs.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Icon(Icons.cached, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            'Données en cache — tirez pour actualiser',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
```

---

### `lib/main.dart` (modify — add OneSignal foreground listener)

**Analog:** `lib/services/notification_service_mobile.dart`

**OneSignal initialization pattern** (notification_service_mobile.dart lines 4-7):
```dart
import 'package:onesignal_flutter/onesignal_flutter.dart';

class NotificationService {
  static void initialize(String appId) {
    OneSignal.initialize(appId);
  }
```

**Existing guard pattern in main.dart** (lines 18-20):
```dart
if (_oneSignalAppId.isNotEmpty) {
  NotificationService.initialize(_oneSignalAppId);
}
```
Apply same guard for foreground listener registration:
```dart
if (_oneSignalAppId.isNotEmpty) {
  NotificationService.initialize(_oneSignalAppId);
  OneSignal.Notifications.addForegroundWillDisplayListener(
    (OSNotificationWillDisplayEvent event) async {
      final data = event.notification.additionalData;
      if (data == null) { event.notification.display(); return; }
      final marque = (data['marque'] as String? ?? '').toLowerCase();
      final categorie = (data['categorie'] as String? ?? '').toLowerCase();
      // Read directly from service — Riverpod unavailable outside widget tree
      final brands = await SubscriptionService.getBrands();
      final categories = await SubscriptionService.getCategories();
      final match = brands.any((b) => marque.contains(b.toLowerCase())) ||
                    categories.any((c) => categorie.contains(c.toLowerCase()));
      if (match) {
        event.notification.display();
      } else {
        event.preventDefault();
      }
    },
  );
}
```
Add import: `import 'package:vigiconso/services/subscription_service.dart';`

**Insertion point:** After `NotificationService.initialize(_oneSignalAppId)` call, before `runApp`.

---

### `lib/screens/rappel_details_page.dart` (modify — add "Suivre la marque" button)

**Analog:** self (`lib/screens/rappel_details_page.dart`)

**Existing `_toggleFavorite` method pattern** (rappel_details_page.dart lines 52-66):
```dart
Future<void> _toggleFavorite() async {
  await FavoritesService.toggleFavorite(Map<String, dynamic>.from(widget.rappel));
  final id = widget.rappel['reference_fiche'] ?? widget.rappel['libelle'] ?? '';
  final fav = await FavoritesService.isFavorite(id);
  if (mounted) {
    setState(() => _isFavorite = fav);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isFavorite ? 'Ajouté aux favoris' : 'Retiré des favoris'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
```
Copy pattern for `_followBrand()`. Access brand via map (NOT typed field — `RappelDetailsPage` uses `dynamic rappel`):
```dart
void _followBrand() async {
  final brand = widget.rappel['marque_produit']?.toString() ?? '';
  if (brand.isEmpty) return;
  await SubscriptionService.addBrand(brand);
  if (mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Marque "$brand" suivie'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
```

**AppBar actions insertion point** (rappel_details_page.dart lines 108-122):
```dart
actions: [
  IconButton(icon: const Icon(Icons.share_outlined), ...),
  IconButton(icon: Icon(_isFavorite ? Icons.favorite : Icons.favorite_border), ...),
  const AppMenu(),
],
```
Add `IconButton` for `_followBrand` before `AppMenu()`. Use `Icons.notifications_active_outlined` / `Icons.notifications_none`.

**Critical:** `RappelDetailsPage` remains `StatefulWidget` (not `ConsumerStatefulWidget`). `SubscriptionService` is accessed as a static method — no Riverpod ref needed.

---

### `lib/screens/rappel_list_screen.dart` (modify — add cache indicator)

**Analog:** self (`lib/screens/rappel_screen.dart`)

**Existing body Column pattern** (rappel_screen.dart lines 403-531):
```dart
body: Column(
  children: [
    // Barre de recherche
    Padding(padding: ..., child: SearchBar(...)),
    Expanded(
      child: rappelsAsync.when(...),
    ),
  ],
),
```
Add `CacheIndicator` widget between search bar and `Expanded`:
```dart
body: Column(
  children: [
    Padding(..., child: SearchBar(...)),
    CacheIndicator(fromCache: ref.watch(isFromCacheProvider)),  // ← ADD
    Expanded(child: rappelsAsync.when(...)),
  ],
),
```

**isFromCacheProvider option A** (simplest — avoids breaking type change):
```dart
// lib/providers/rappel_provider.dart — add below existing provider
final isFromCacheProvider = StateProvider<bool>((ref) => false);
```
`RappelNotifier.refresh()` sets it as a side effect:
```dart
Future<void> refresh({...}) async {
  state = const AsyncValue.loading();
  state = await AsyncValue.guard(() async {
    final result = await RappelService.fetchRappels(...);
    // Side-effect: update cache flag
    ref.read(isFromCacheProvider.notifier).state = result['fromCache'] as bool? ?? false;
    if (result.containsKey('error')) throw Exception(result['error']);
    return ...;
  });
}
```

---

### `lib/screens/main_screen.dart` (modify — add 5th "Alertes" tab)

**Analog:** self (`lib/screens/main_screen.dart`)

**Current _screens list** (main_screen.dart lines 18-23):
```dart
final List<Widget> _screens = const [
  custom.HomeScreen(),
  CategoriesScreen(),
  FavoritesScreen(),
  BarcodeScannerPage(),
];
```
Add `AlertesScreen()` (which contains inner `DefaultTabController` with "Fil" + "Abonnements" sub-tabs).

**Current NavigationBar destinations** (main_screen.dart lines 40-70):
```dart
destinations: [
  NavigationDestination(icon: Badge(...), label: 'Accueil'),
  const NavigationDestination(icon: Icon(Icons.list_alt_outlined), label: 'Rappels'),
  const NavigationDestination(icon: Icon(Icons.favorite_outline), label: 'Favoris'),
  const NavigationDestination(icon: Icon(Icons.qr_code_scanner_outlined), label: 'Scanner'),
],
```
Add before Scanner:
```dart
const NavigationDestination(
  icon: Icon(Icons.notifications_none_outlined),
  selectedIcon: Icon(Icons.notifications),
  label: 'Alertes',
),
```

---

## Shared Patterns

### AsyncNotifier provider + `ref.invalidateSelf()`
**Source:** `lib/providers/favorites_provider.dart` lines 10-26
**Apply to:** `lib/providers/subscription_provider.dart`
```dart
class FavoritesNotifier extends AsyncNotifier<List<Rappel>> {
  @override
  Future<List<Rappel>> build() async { ... }

  Future<void> toggle(Map<String, dynamic> rappelMap) async {
    await FavoritesService.toggleFavorite(rappelMap);
    ref.invalidateSelf(); // re-calls build() to reflect updated state
  }
}

final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<Rappel>>(FavoritesNotifier.new);
```

### synchronized Lock for write serialization
**Source:** `lib/services/favorites_service.dart` lines 5-7, 28-39
**Apply to:** `lib/services/subscription_service.dart`
```dart
static final _lock = Lock();

static Future<void> toggleFavorite(Map<String, dynamic> rappel) async {
  await _lock.synchronized(() async {
    // all reads + writes inside the lock
    // private unlocked helpers — never call _lock.synchronized() inside
  });
}
```
Rule: all public mutations go through `_lock.synchronized`. Private helpers (`_addUnlocked`, `_removeUnlocked`, `_syncTagsUnlocked`) are called only from within a locked block and must NOT call `_lock.synchronized` themselves.

### AsyncValue.when loading/error/data
**Source:** `lib/screens/rappel_screen.dart` lines 432-519
**Apply to:** `lib/screens/mes_alertes_screen.dart`, `lib/screens/alertes_screen.dart`
```dart
rappelsAsync.when(
  loading: () => ListView.builder(
    itemCount: 6,
    itemBuilder: (_, __) => const RappelCardShimmer(),
  ),
  error: (e, _) => _buildErrorState(),
  data: (rappels) { ... },
),
```

### SnackBar floating feedback
**Source:** `lib/screens/favorites_screen.dart` lines 20-25, `lib/screens/rappel_details_page.dart` lines 57-65
**Apply to:** `lib/screens/alertes_screen.dart`, `lib/screens/rappel_details_page.dart` (`_followBrand`)
```dart
if (mounted) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text('...'),
      duration: const Duration(seconds: 2),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
```

### Dynamic map access in RappelDetailsPage
**Source:** `lib/screens/rappel_details_page.dart` throughout
**Apply to:** "Suivre la marque" button in `rappel_details_page.dart`
```dart
// Use map access, NOT typed field — widget.rappel is dynamic
final brand = widget.rappel['marque_produit']?.toString() ?? '';
```
Do NOT use `widget.rappel.marqueProduit` — that would require `RappelDetailsPage` to accept a typed `Rappel` (deferred to Phase 6).

### OneSignal guard pattern
**Source:** `lib/main.dart` lines 18-20
**Apply to:** foreground listener registration in `lib/main.dart`
```dart
if (_oneSignalAppId.isNotEmpty) {
  // all OneSignal calls inside this guard
}
```

### ConsumerWidget imports
**Source:** `lib/screens/favorites_screen.dart` lines 1-9
**Apply to:** `lib/screens/alertes_screen.dart`, `lib/screens/mes_alertes_screen.dart`
```dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
```

---

## Test Pattern Assignments

### `test/subscription_service_test.dart` (unit, CRUD)

**Analog:** `test/read_status_service_test.dart`

**Test file structure** (read_status_service_test.dart lines 1-9):
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/services/read_status_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ReadStatusService', () { ... });
}
```
Copy: replace `ReadStatusService` with `SubscriptionService`. `setUp` must clear both keys: `SharedPreferences.setMockInitialValues({})`.

**Idempotency test pattern** (read_status_service_test.dart lines 22-27):
```dart
test('markAsRead — idempotent (appels multiples sans doublon)', () async {
  await ReadStatusService.markAsRead('REF-001');
  await ReadStatusService.markAsRead('REF-001');
  final readSet = await ReadStatusService.getReadIds();
  expect(readSet.where((id) => id == 'REF-001').length, equals(1));
});
```
Apply for `addBrand` idempotency test.

**Key behaviors to test:**
- `addBrand('Nestlé')` → `getBrands()` returns `['Nestlé']`
- `addBrand` idempotent (duplicate not added)
- `removeBrand('Nestlé')` → `getBrands()` returns `[]`
- `addCategory('alimentation')` → `getCategories()` returns `['alimentation']`
- `removeCategory` removes it

---

### `test/mes_alertes_provider_test.dart` (unit, transform)

**Analog:** `test/favorites_provider_test.dart`

**Provider type assertion pattern** (favorites_provider_test.dart lines 8-10):
```dart
test('provider is defined with correct type', () {
  expect(favoritesProvider, isA<AsyncNotifierProvider<FavoritesNotifier, List<Rappel>>>());
});
```
Apply for `mesAlertesProvider` type check: `isA<Provider<AsyncValue<List<Rappel>>>>()`.

**ProviderContainer pattern** — for testing derived providers, use `ProviderContainer` with overrides:
```dart
test('mesAlertesProvider returns empty list when subscriptions are empty', () async {
  final container = ProviderContainer(
    overrides: [
      rappelServiceProvider.overrideWith(() => _RappelNotifierStub()),
      subscriptionProvider.overrideWith(() => _SubscriptionNotifierEmpty()),
    ],
  );
  addTearDown(container.dispose);
  // wait for providers to settle
  await container.read(mesAlertesProvider.future); // not applicable for derived Provider
  final result = container.read(mesAlertesProvider);
  expect(result.value, isEmpty);
});
```

**Key behaviors to test:**
- When `subscriptionProvider` is empty → `mesAlertesProvider` returns `AsyncValue.data([])`
- When `subscriptionProvider` has brand 'Nestlé' and rappel has `marqueProduit: 'Nestlé'` → returns that rappel
- When `rappelServiceProvider` is loading → `mesAlertesProvider` returns `AsyncValue.loading()`

---

### `test/alertes_screen_test.dart` (widget, CRUD)

**Analog:** `test/favorites_shimmer_test.dart`

**Notifier override pattern** (favorites_shimmer_test.dart lines 11-19):
```dart
class _LoadingNotifier extends FavoritesNotifier {
  @override
  Future<List<Rappel>> build() => Completer<List<Rappel>>().future;
}

class _EmptyNotifier extends FavoritesNotifier {
  @override
  Future<List<Rappel>> build() async => [];
}
```
Apply: `_LoadingSubscriptionNotifier` (returns `Completer.future`), `_FilledSubscriptionNotifier` (returns fake `Subscriptions`).

**ProviderScope override pump pattern** (favorites_shimmer_test.dart lines 21-36):
```dart
await tester.pumpWidget(
  ProviderScope(
    overrides: [
      favoritesProvider.overrideWith(_LoadingNotifier.new),
    ],
    child: const MaterialApp(home: FavoritesScreen()),
  ),
);
await tester.pump();
expect(find.byType(RappelCardShimmer), findsWidgets);
```
Apply for `AlertesScreen` with `subscriptionProvider` overrides.

**Key behaviors to test:**
- `AlertesScreen` shows shimmer while `subscriptionProvider` is loading
- `AlertesScreen` shows brand list when subscriptions have data
- Delete icon tap triggers `removeBrand` on the notifier

---

### `test/mes_alertes_screen_test.dart` (widget, request-response)

**Analog:** `test/favorites_shimmer_test.dart`

Apply same `ProviderScope` override pattern with `mesAlertesProvider` overrides.

**Key behaviors to test:**
- Shows `RappelCardShimmer` while `mesAlertesProvider` is `AsyncValue.loading()`
- Shows empty state text when `mesAlertesProvider` returns `AsyncValue.data([])`
- Shows list of cards when `mesAlertesProvider` returns data

---

### `test/cache_indicator_test.dart` (widget, transform)

**Analog:** `test/rappel_details_widget_test.dart`

**Widget pump pattern** (rappel_details_widget_test.dart lines 6-25):
```dart
testWidgets('shows Lots concernés section when conditionnements is present', (tester) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RappelDetailsPage(rappel: rappel),
    ),
  );
  await tester.pump();
  expect(find.text('Lots concernés'), findsOneWidget);
});
```
Apply: pump `CacheIndicator` directly (no ProviderScope needed — it takes a `bool` param):
```dart
testWidgets('shows banner when fromCache is true', (tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(body: CacheIndicator(fromCache: true)),
    ),
  );
  await tester.pump();
  expect(find.textContaining('cache'), findsOneWidget);
  expect(find.byIcon(Icons.cached), findsOneWidget);
});

testWidgets('is invisible when fromCache is false', (tester) async {
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(body: CacheIndicator(fromCache: false)),
    ),
  );
  await tester.pump();
  expect(find.byType(SizedBox), findsOneWidget); // returns SizedBox.shrink()
  expect(find.byIcon(Icons.cached), findsNothing);
});
```

---

### `test/notification_filter_test.dart` (unit, event-driven)

**No close analog** — OneSignal `OSNotificationWillDisplayEvent` cannot be easily mocked.

**Recommended pattern:** Extract filter logic into a pure function, test the function independently:
```dart
// In a helper (or tested inline):
bool matchesSubscriptions(
  String marque,
  String categorie,
  List<String> brands,
  List<String> categories,
) {
  final brandMatch = brands.any((b) => marque.toLowerCase().contains(b.toLowerCase()));
  final catMatch = categories.any((c) => categorie.toLowerCase().contains(c.toLowerCase()));
  return brandMatch || catMatch;
}
```
Test this pure function:
```dart
test('returns true when brand matches', () {
  expect(matchesSubscriptions('Nestlé', '', ['nestlé'], []), isTrue);
});
test('returns false when no subscription matches', () {
  expect(matchesSubscriptions('Samsung', 'alimentation', [], []), isFalse);
});
test('returns true when category matches', () {
  expect(matchesSubscriptions('', 'alimentation > fruits', [], ['alimentation']), isTrue);
});
```
**No ProviderScope or Widget pump needed** — pure function tests use `test()` not `testWidgets()`.

---

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `test/notification_filter_test.dart` | test | event-driven | No existing OneSignal mock pattern in codebase; use extracted pure-function approach instead |

---

## Critical Implementation Notes for Planner

1. **`mesAlertesProvider` data access:** `rappelServiceProvider` returns `List<Rappel>` (typed). Use `r.marqueProduit` (not `r['marque_produit']`). Call `r.toJson()` only when passing to `RappelDetailsPage` (which accepts `dynamic`).

2. **`isFromCacheProvider` approach:** Use Option A (separate `StateProvider<bool>`) to avoid breaking the `rappelServiceProvider` type. `RappelNotifier.refresh()` sets it as a side effect inside `AsyncValue.guard`. Import: add `isFromCacheProvider` to `lib/providers/rappel_provider.dart`.

3. **`RappelDetailsPage` remains `StatefulWidget`** — the "Suivre la marque" button uses `SubscriptionService.addBrand()` directly (static method, no Riverpod). No conversion to `ConsumerStatefulWidget` needed.

4. **`AlertesScreen` inner tab layout:** Use `DefaultTabController` with `TabBar` + `TabBarView` inside one `Scaffold`. Two tabs: "Fil" (shows `MesAlertesScreen` inline) and "Abonnements" (shows CRUD list). This avoids needing both `AlertesScreen` and `MesAlertesScreen` as separate bottom-nav tabs.

5. **OneSignal listener reads subscriptions from service, not Riverpod:** `SubscriptionService.getBrands()` is called inside the async listener callback (not at registration time) to avoid stale data (RESEARCH.md Pitfall 5).

6. **Category key vs. label:** Store category keys (e.g., `'alimentation'`) in `SubscriptionService`. The `mesAlertesProvider` filter uses `contains` on the lowercase key against `rappel.categorieProduit.toLowerCase()` — this works because `'alimentation > fruits'`.contains(`'alimentation'`) is true.

---

## Metadata

**Analog search scope:** `lib/`, `test/`
**Files scanned:** 20
**Pattern extraction date:** 2026-06-20
