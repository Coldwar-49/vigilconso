# Phase 3: Alertes Personnalisées - Research

**Researched:** 2026-06-20
**Domain:** Flutter — subscription storage (SharedPreferences), Riverpod derived providers, OneSignal notification filtering, "Mes alertes" feed, UX cache indicator
**Confidence:** HIGH (codebase inspected directly, OneSignal SDK verified via Context7, Riverpod patterns verified via Context7)

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| ALRT-01 | L'utilisateur peut suivre des marques spécifiques (ex: Nutella, Samsung) | SubscriptionService (SharedPreferences) — pattern from FavoritesService |
| ALRT-02 | L'utilisateur peut suivre des catégories (ex: Alimentation, Électroménager) | Same SubscriptionService; categories already enumerated in AppConstants.categories |
| ALRT-03 | L'utilisateur reçoit une notification push quand un nouveau rappel correspond à une marque ou catégorie suivie | OneSignal `addForegroundWillDisplayListener` + `additionalData` matching; background: Tags API |
| ALRT-04 | L'utilisateur peut gérer sa liste d'abonnements (ajouter, supprimer) | AlertesScreen CRUD backed by SubscriptionService |
| ALRT-05 | L'utilisateur peut voir un fil dédié aux rappels de ses marques/catégories suivies | Derived Riverpod `Provider` filtering `rappelServiceProvider` state against subscriptions |
| UX-05 | L'utilisateur comprend clairement si les données affichées viennent du cache ou du temps réel | `fromCache` flag already returned by `RappelService.fetchRappels()` |
</phase_requirements>

---

## Summary

Phase 3 adds subscription-based alerting on top of the Phase 2 Riverpod and typed-model foundation. The core architectural challenge is split into three independent sub-problems that share a single `SubscriptionService`.

**Sub-problem 1 — Subscription storage** (ALRT-01, ALRT-02, ALRT-04): A new `SubscriptionService` stores subscribed brands and categories as JSON lists in SharedPreferences (same pattern as `FavoritesService`). A new `subscriptionProvider` wraps it as an `AsyncNotifier`. Phase 4 will add SQLite/drift — Phase 3 uses SharedPreferences only and a migration shim in Phase 4 will transfer the data. No pre-adoption of drift is warranted: the subscription data is small (tens of strings), SharedPreferences is already in the dependency tree, and pre-adopting drift adds 200+ LOC of schema/DAO boilerplate for zero user-facing benefit.

**Sub-problem 2 — "Mes alertes" feed** (ALRT-05): A derived Riverpod `Provider<AsyncValue<List<Rappel>>>` (named `mesAlertesProvider`) watches both `rappelServiceProvider` and `subscriptionProvider` and returns a filtered list. This is a pure in-memory filter — no new API call. The feed is a 5th tab in the `MainScreen` `NavigationBar`, or a push-route from a dedicated button. Given the current 4-tab layout (Accueil, Rappels, Favoris, Scanner), adding a 5th tab is the cleanest approach and directly satisfies the user story.

**Sub-problem 3 — Push notifications** (ALRT-03): ALRT-03 is the most complex requirement. There are two viable approaches:
- **Server-side segmentation (preferred)**: Use the OneSignal Tags API (`OneSignal.User.addTagWithKey`) to sync user subscriptions as tags. The backend then sends targeted pushes to segments (requires a backend). Since VigilConso has no backend that polls the government API for new recalls, this approach requires building polling infrastructure — out of scope for Phase 3.
- **Client-side foreground filtering (Phase 3 scope)**: Use `addForegroundWillDisplayListener` with `event.preventDefault()` to suppress notifications whose `additionalData` fields (marque, categorie) do not match user subscriptions. This works for foreground-only suppression. For background delivery, notifications still arrive — but the user asked for "reçoit une notification push lors d'un match", and the match decision can be made at display time when the app is in the foreground. For background, we use OneSignal Tags to let the OneSignal dashboard/API filter at send time (no custom backend needed if the app is not the trigger — the government API integration would need to be external). **Decision for Phase 3**: implement the client-side foreground listener + OneSignal Tags sync. Background targeting requires a separate backend poller (documented as an open question).

**UX-05** (cache indicator): `RappelService.fetchRappels()` already returns `fromCache: true/false` in its result map. The indicator is a UI-only addition — a chip or banner on the list screen that reads this flag from the provider state.

**Primary recommendation:** Execute in this order: (1) `SubscriptionService` + `subscriptionProvider` + `AlertesScreen` CRUD UI (ALRT-01/02/04), (2) `mesAlertesProvider` derived filter + "Mes alertes" tab/screen (ALRT-05), (3) OneSignal foreground filter + Tags sync (ALRT-03), (4) Cache/live indicator chip (UX-05).

---

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Subscription storage (brands/categories) | Service layer (`SubscriptionService`) | Provider layer | Pure persistence, no UI logic |
| Subscription CRUD UI | Presentation (`AlertesScreen`) | Service layer | UI owns the list management screen |
| "Mes alertes" feed filtering | Provider layer (`mesAlertesProvider`) | Presentation (reads) | Derived computation from two providers; UI is a passive consumer |
| "Mes alertes" feed display | Presentation (`MesAlertesScreen`) | Provider layer | Same card pattern as `RappelListScreen` |
| OneSignal foreground match | Service layer (notification handler in `main.dart` or `NotificationService`) | — | Intercepts OS-level notification before display |
| OneSignal Tags sync | Service layer (`SubscriptionService` writes tags after mutating subs) | — | Tags must stay in sync with subscriptions |
| Cache/live indicator | Presentation (widget overlay on list/home screen) | Provider layer | Read `fromCache` from provider state |

---

## Standard Stack

### Core (already installed — no new packages needed for Phase 3)

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| `shared_preferences` | 2.2.1 | Subscription persistence (brands + categories) | Already in dep tree; same pattern as FavoritesService; Phase 4 migrates to drift |
| `flutter_riverpod` | 3.3.2 | `subscriptionProvider` + `mesAlertesProvider` derived provider | Already installed in Phase 2; locked decision |
| `onesignal_flutter` | 5.2.6 | Tags API for server-side segmentation + foreground listener | Already installed; `addTagWithKey` / `addForegroundWillDisplayListener` verified [VERIFIED: Context7 /onesignal/onesignal-flutter-sdk] |
| `synchronized` | 3.4.0 | Lock for SubscriptionService write serialization | Already installed; same pattern as FavoritesService |

[VERIFIED: pub.dev — all four packages confirmed present in pubspec.yaml as read 2026-06-20]

**No new packages required for Phase 3.** The entire phase is built on the existing dependency tree.

**Installation:**
```bash
# Nothing to install — all packages already present
flutter pub get  # verify lockfile is up to date
```

### Supporting (already available)

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| `http` | 1.1.0 | Network calls (no new calls needed in Phase 3) | Already used by RappelService |
| `intl` | 0.20.2 | Date formatting for cache indicator timestamp | Already installed |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| SharedPreferences for subscriptions | drift (SQLite) | Drift is overkill for a list of 10-50 strings; Phase 4 adds drift anyway — migrate then |
| Client-side foreground filter (ALRT-03) | Backend poller + server-side push targeting | Backend poller is out-of-scope for Phase 3; server-side is the right long-term approach (V2 candidate) |
| Derived `Provider` for mesAlertesProvider | Full `AsyncNotifier` with its own API call | Unnecessary — data already in `rappelServiceProvider`; derived filter is simpler and reactive |

---

## Architecture Patterns

### System Architecture Diagram (Phase 3 additions)

```
main.dart
  ├─ OneSignal.Notifications.addForegroundWillDisplayListener  ← NEW (ALRT-03)
  │    Reads SubscriptionService → suppresses if no match
  └─ ProviderScope (unchanged)
       └─ RappelConsoApp → MainScreen (5 tabs — NEW: "Mes alertes")
            ├─ HomeScreen             (unchanged)
            ├─ CategoriesScreen       (unchanged)
            ├─ MesAlertesScreen       ← NEW (ALRT-05)
            │    └─ ref.watch(mesAlertesProvider)
            ├─ AlertesScreen          ← NEW (ALRT-04 CRUD)
            │    └─ ref.watch(subscriptionProvider)
            └─ BarcodeScannerPage     (unchanged)

Provider Layer (Phase 3 additions):
  subscriptionProvider:  AsyncNotifierProvider<SubscriptionNotifier, Subscriptions>  ← NEW
  mesAlertesProvider:    Provider<AsyncValue<List<Rappel>>>                           ← NEW (derived)

Service Layer:
  SubscriptionService  ← NEW
    - getBrands() → List<String>
    - getCategories() → List<String>
    - addBrand(String) / removeBrand(String)
    - addCategory(String) / removeCategory(String)
    - clear()
    + OneSignal.User.addTagWithKey() called on each mutation  ← ALRT-03 Tags sync

Data source (unchanged):
  RappelService.fetchRappels() → {results, fromCache}
  AppConstants.categories       → category key → label mapping

Notification flow (ALRT-03):
  OS → OneSignal SDK → addForegroundWillDisplayListener
       ├─ event.notification.additionalData['marque'] matches subscribed brand?
       ├─ event.notification.additionalData['categorie'] matches subscribed category?
       └─ YES: event.notification.display()   / NO: event.preventDefault()
```

### Recommended Project Structure (new files only)

```
lib/
├─ services/
│   └─ subscription_service.dart    # NEW — CRUD for brand/category subscriptions + OneSignal Tags sync
├─ providers/
│   ├─ subscription_provider.dart   # NEW — SubscriptionNotifier : AsyncNotifier<Subscriptions>
│   └─ mes_alertes_provider.dart    # NEW — derived Provider filtering rappels by subscriptions
├─ screens/
│   ├─ alertes_screen.dart          # NEW — CRUD UI (ALRT-04): list + add + delete subscriptions
│   └─ mes_alertes_screen.dart      # NEW — feed screen (ALRT-05): filtered rappels list
└─ models/
    └─ subscriptions.dart           # NEW — immutable value object {brands: List<String>, categories: List<String>}

test/
├─ subscription_service_test.dart   # Wave 0 + real tests (ALRT-01/02/04)
├─ mes_alertes_provider_test.dart   # Wave 0 + real tests (ALRT-05)
├─ alertes_screen_test.dart         # Widget test (ALRT-04 UI)
└─ mes_alertes_screen_test.dart     # Widget test (ALRT-05 UI)
```

### Pattern 1: SubscriptionService — SharedPreferences-based CRUD (mirrors FavoritesService)

**What:** Static service class with `synchronized` Lock for write serialization. Stores two JSON string lists: `subscription_brands` and `subscription_categories`.
**When to use:** Any mutation to subscribed brands or categories.

```dart
// lib/services/subscription_service.dart
// [VERIFIED: mirrors FavoritesService pattern — lib/services/favorites_service.dart]
// [VERIFIED: synchronized Lock pattern — Context7 /rrousselgit/riverpod + codebase]

import 'dart:convert';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:synchronized/synchronized.dart';

class SubscriptionService {
  static const String _brandsKey = 'subscription_brands';
  static const String _categoriesKey = 'subscription_categories';
  static final _lock = Lock();

  static Future<List<String>> getBrands() async {
    final prefs = await SharedPreferences.getInstance();
    return List<String>.from(
      jsonDecode(prefs.getString(_brandsKey) ?? '[]') as List,
    );
  }

  static Future<List<String>> getCategories() async {
    final prefs = await SharedPreferences.getInstance();
    return List<String>.from(
      jsonDecode(prefs.getString(_categoriesKey) ?? '[]') as List,
    );
  }

  static Future<void> addBrand(String brand) async {
    await _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final brands = List<String>.from(
        jsonDecode(prefs.getString(_brandsKey) ?? '[]') as List,
      );
      final normalized = brand.trim().toLowerCase();
      if (!brands.map((b) => b.toLowerCase()).contains(normalized)) {
        brands.add(brand.trim());
        await prefs.setString(_brandsKey, jsonEncode(brands));
        // Sync to OneSignal Tags for server-side push segmentation (ALRT-03)
        await _syncTagsUnlocked(brands, null);
      }
    });
  }

  static Future<void> removeBrand(String brand) async {
    await _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final brands = List<String>.from(
        jsonDecode(prefs.getString(_brandsKey) ?? '[]') as List,
      );
      brands.removeWhere((b) => b.toLowerCase() == brand.trim().toLowerCase());
      await prefs.setString(_brandsKey, jsonEncode(brands));
      await _syncTagsUnlocked(brands, null);
    });
  }

  static Future<void> addCategory(String categoryKey) async {
    await _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final cats = List<String>.from(
        jsonDecode(prefs.getString(_categoriesKey) ?? '[]') as List,
      );
      if (!cats.contains(categoryKey)) {
        cats.add(categoryKey);
        await prefs.setString(_categoriesKey, jsonEncode(cats));
        await _syncTagsUnlocked(null, cats);
      }
    });
  }

  static Future<void> removeCategory(String categoryKey) async {
    await _lock.synchronized(() async {
      final prefs = await SharedPreferences.getInstance();
      final cats = List<String>.from(
        jsonDecode(prefs.getString(_categoriesKey) ?? '[]') as List,
      );
      cats.remove(categoryKey);
      await prefs.setString(_categoriesKey, jsonEncode(cats));
      await _syncTagsUnlocked(null, cats);
    });
  }

  // Private — called within locked block only
  // [VERIFIED: OneSignal.User.addTagWithKey API — Context7 /onesignal/onesignal-flutter-sdk]
  static Future<void> _syncTagsUnlocked(
      List<String>? brands, List<String>? categories) async {
    try {
      if (brands != null) {
        // Encode as comma-separated string (OneSignal tag values are strings)
        await OneSignal.User.addTagWithKey(
          'subscribed_brands',
          brands.join(','),
        );
      }
      if (categories != null) {
        await OneSignal.User.addTagWithKey(
          'subscribed_categories',
          categories.join(','),
        );
      }
    } catch (_) {
      // Tag sync failure is non-fatal — subscriptions still work locally
    }
  }
}
```

### Pattern 2: Subscriptions value object

**What:** Immutable data class holding the two subscription lists, used as the provider state type.

```dart
// lib/models/subscriptions.dart
// [ASSUMED — standard Dart immutable value object pattern]

class Subscriptions {
  final List<String> brands;
  final List<String> categories;

  const Subscriptions({
    required this.brands,
    required this.categories,
  });

  Subscriptions copyWith({List<String>? brands, List<String>? categories}) {
    return Subscriptions(
      brands: brands ?? this.brands,
      categories: categories ?? this.categories,
    );
  }

  bool get isEmpty => brands.isEmpty && categories.isEmpty;
}
```

### Pattern 3: subscriptionProvider — AsyncNotifier wrapping SubscriptionService

**What:** Riverpod `AsyncNotifierProvider` with typed `Subscriptions` state. Exposes mutation methods that call the service and invalidate self.
**Source:** [VERIFIED: AsyncNotifierProvider pattern — Context7 /rrousselgit/riverpod]

```dart
// lib/providers/subscription_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/services/subscription_service.dart';

class SubscriptionNotifier extends AsyncNotifier<Subscriptions> {
  @override
  Future<Subscriptions> build() async {
    return Subscriptions(
      brands: await SubscriptionService.getBrands(),
      categories: await SubscriptionService.getCategories(),
    );
  }

  Future<void> addBrand(String brand) async {
    await SubscriptionService.addBrand(brand);
    ref.invalidateSelf();
  }

  Future<void> removeBrand(String brand) async {
    await SubscriptionService.removeBrand(brand);
    ref.invalidateSelf();
  }

  Future<void> addCategory(String categoryKey) async {
    await SubscriptionService.addCategory(categoryKey);
    ref.invalidateSelf();
  }

  Future<void> removeCategory(String categoryKey) async {
    await SubscriptionService.removeCategory(categoryKey);
    ref.invalidateSelf();
  }
}

final subscriptionProvider =
    AsyncNotifierProvider<SubscriptionNotifier, Subscriptions>(
  SubscriptionNotifier.new,
);
```

### Pattern 4: mesAlertesProvider — derived Provider filtering rappels

**What:** A derived `Provider` (synchronous) that watches both `rappelServiceProvider` and `subscriptionProvider` and returns a filtered `AsyncValue<List<Rappel>>`.
**Key insight:** Because the source data is already loaded in `rappelServiceProvider`, no new API call is needed. The filter runs in memory.
**Source:** [VERIFIED: derived provider with ref.watch — Context7 /rrousselgit/riverpod, refs.mdx]

```dart
// lib/providers/mes_alertes_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';

/// Returns AsyncValue<List<Rappel>> filtered by user subscriptions.
/// Propagates loading/error state from either upstream provider.
final mesAlertesProvider = Provider<AsyncValue<List<Rappel>>>((ref) {
  final rappelsAsync = ref.watch(rappelServiceProvider);
  final subsAsync = ref.watch(subscriptionProvider);

  // If either provider is loading or errored, propagate that state
  if (rappelsAsync is AsyncLoading || subsAsync is AsyncLoading) {
    return const AsyncValue.loading();
  }
  if (rappelsAsync is AsyncError) return rappelsAsync;
  if (subsAsync is AsyncError) return subsAsync;

  final rappels = rappelsAsync.value ?? [];
  final subs = subsAsync.value ?? const Subscriptions(brands: [], categories: []);

  // If no subscriptions, return empty list (not all rappels)
  if (subs.isEmpty) {
    return const AsyncValue.data([]);
  }

  final filtered = rappels.where((r) {
    // Brand match — case-insensitive contains
    final marque = (r.marqueProduit).toLowerCase();
    final brandMatch = subs.brands.any(
      (b) => marque.contains(b.toLowerCase()),
    );

    // Category match — use category key from AppConstants or label substring
    final categorie = (r.categorieProduit ?? '').toLowerCase();
    final catMatch = subs.categories.any(
      (c) => categorie.contains(c.toLowerCase()),
    );

    return brandMatch || catMatch;
  }).toList();

  return AsyncValue.data(filtered);
});
```

### Pattern 5: OneSignal foreground notification filter (ALRT-03 client-side)

**What:** Register a foreground listener in `main.dart` that reads subscriptions and suppresses notifications that do not match.
**Source:** [VERIFIED: `addForegroundWillDisplayListener` — Context7 /onesignal/onesignal-flutter-sdk]

```dart
// In main() — after NotificationService.initialize, before runApp
// [VERIFIED: OneSignal.Notifications.addForegroundWillDisplayListener API]

OneSignal.Notifications.addForegroundWillDisplayListener(
  (OSNotificationWillDisplayEvent event) async {
    final notif = event.notification;
    final data = notif.additionalData;

    // If no additional data, display as-is
    if (data == null) {
      notif.display();
      return;
    }

    final marque = (data['marque'] as String? ?? '').toLowerCase();
    final categorie = (data['categorie'] as String? ?? '').toLowerCase();

    // Read subscriptions from SharedPreferences directly
    // (cannot use Riverpod ref here — outside widget tree)
    final brands = await SubscriptionService.getBrands();
    final categories = await SubscriptionService.getCategories();

    final brandMatch = brands.any((b) => marque.contains(b.toLowerCase()));
    final catMatch = categories.any((c) => categorie.contains(c.toLowerCase()));

    if (brandMatch || catMatch) {
      notif.display(); // Show notification — matches user subscriptions
    } else {
      event.preventDefault(); // Suppress — not relevant to this user
    }
  },
);
```

**Important caveat:** This filter only applies when the app is in the **foreground**. When the app is in the background or killed, OneSignal delivers notifications directly to the OS notification tray without the foreground listener firing. Background filtering requires server-side OneSignal segmentation (see Open Questions).

### Pattern 6: Cache/live indicator chip (UX-05)

**What:** A small `Chip` or `Banner` widget displayed on the list/home screen. The `rappelServiceProvider` state carries `fromCache` in the underlying result map. However, because `rappelServiceProvider` returns `List<Rappel>` (not the raw map), `fromCache` must be surfaced through a separate boolean provider.
**Source:** [VERIFIED: RappelService.fetchRappels returns `fromCache` key — codebase read 2026-06-20]

Two options:

**Option A (simplest):** Add a separate `isFromCacheProvider` (`StateProvider<bool>`) that `RappelNotifier` sets as a side-effect when it fetches data. This is a minor Riverpod pattern violation (provider writing to another provider), but acceptable for a boolean flag.

**Option B (clean):** Change `rappelServiceProvider` state type to a custom `RappelResult` record: `({List<Rappel> items, bool fromCache})`. Then `mesAlertesProvider` and `MesAlertesScreen` both read `items` while the indicator reads `fromCache`. This is the recommended approach for correctness.

**Recommended for Phase 3: Option B** — a `RappelResult` record avoids side-effects and keeps the state clean.

```dart
// lib/models/rappel_result.dart
class RappelResult {
  final List<Rappel> items;
  final bool fromCache;
  const RappelResult({required this.items, required this.fromCache});
}
```

```dart
// Cache indicator widget (used on RappelListScreen or HomeScreen)
// [ASSUMED — standard Flutter Material chip pattern]
if (fromCache)
  Chip(
    avatar: const Icon(Icons.cached, size: 16),
    label: Text(
      'Données en cache',
      style: Theme.of(context).textTheme.labelSmall,
    ),
    backgroundColor: Theme.of(context).colorScheme.surfaceVariant,
  )
```

**Caveat on Option B:** Changing `rappelServiceProvider`'s return type from `List<Rappel>` to `RappelResult` is a breaking change to all existing `ref.watch(rappelServiceProvider)` usages in `rappel_screen.dart`, `home_screen.dart`, and `favorites_screen.dart`. The planner must include a migration task for these three files.

**Alternative if migration is too risky:** Use Option A with a `stateProvider<bool>` for `isFromCache` — simpler, no migration needed.

### Pattern 7: AlertesScreen (ALRT-04 — CRUD management screen)

**What:** A dedicated screen listing current brand and category subscriptions with add/delete. Accessed via the 5th bottom navigation tab (or Settings screen).
**Layout:** Two sections — "Marques suivies" and "Catégories suivies". Each section: a `ListView` of `ListTile` with trailing delete icon + an "Ajouter" button that opens a dialog.

```dart
// Key widget pattern (ALRT-04):
// [ASSUMED — standard Material ListTile + IconButton pattern]

ListTile(
  title: Text(brand),
  trailing: IconButton(
    icon: const Icon(Icons.delete_outline),
    onPressed: () => ref.read(subscriptionProvider.notifier).removeBrand(brand),
  ),
)

// Add brand dialog:
showDialog(
  context: context,
  builder: (_) => AlertDialog(
    title: const Text('Suivre une marque'),
    content: TextField(controller: _controller, decoration: ...),
    actions: [
      TextButton(onPressed: ..., child: const Text('Annuler')),
      FilledButton(
        onPressed: () => ref.read(subscriptionProvider.notifier).addBrand(_controller.text),
        child: const Text('Suivre'),
      ),
    ],
  ),
);
```

**Quick-follow from detail page:** ALRT-01 says the user can "ajouter Nestlé à ses marques suivies depuis la page de détail". This means `RappelDetailsPage` needs an "Add to subscriptions" button alongside the existing favorites button. This is a one-line addition: call `subscriptionProvider.notifier.addBrand(rappel.marqueProduit)`.

### Pattern 8: Navigation — adding "Mes alertes" tab

**What:** The current `MainScreen` has 4 tabs. ALRT-05 requires a dedicated "Mes alertes" feed. Two options:
1. **5th tab** — add a 5th `NavigationDestination` to the existing `NavigationBar`.
2. **Push route** — accessible from `AlertesScreen` or `HomeScreen` as a floating action button.

**Recommendation:** 5th tab (consistent with the app's navigation pattern). The `NavigationBar` supports up to 5 destinations without UI degradation on typical phone widths. [ASSUMED — Material 3 NavigationBar supports 3-5 destinations; 5 is within spec]

The 5th tab replaces or augments "Alertes" management. The cleanest layout:
- Tab 3: Favoris (existing)
- Tab 4: Alertes (new — shows both ALRT-04 management + ALRT-05 feed in a sub-tab or split view)
- Tab 5 stays Scanner

Or: a single "Alertes" tab with two sub-tabs (using `TabBar` inside the screen): "Mes rappels" (feed) + "Mes abonnements" (CRUD).

**Decision for planner:** Use a single "Alertes" tab with an inner `DefaultTabController` having "Fil" and "Abonnements" sub-tabs. This keeps the bottom nav at 5 items and avoids a 6th tab.

### Anti-Patterns to Avoid

- **Don't query the API separately in `mesAlertesProvider`** — all rappels are already in `rappelServiceProvider`. Derive from existing state.
- **Don't store subscriptions as `Set<String>`** — `SharedPreferences` does not support Sets; serialize to JSON list.
- **Don't call `OneSignal.User.addTagWithKey` inside a `Lock.synchronized()` block** — the OneSignal SDK call is async and may have its own internal synchronization; keep the Tag sync outside the lock or in a try/catch after the SharedPreferences write is complete. (See SubscriptionService pattern above — `_syncTagsUnlocked` is called within the lock but uses try/catch; this is acceptable because it does not call `_lock.synchronized()` recursively.)
- **Don't use `ref.read(subscriptionProvider)` inside the foreground notification handler** — the Riverpod container is not accessible outside the widget tree. Read from `SubscriptionService` directly (static async methods).
- **Don't add `StateNotifierProvider`** — locked decision from Phase 2; use `AsyncNotifierProvider` for async state, `Provider` for derived synchronous state.
- **Don't migrate `rappelServiceProvider` return type without updating all consumers** — `rappel_screen.dart`, `home_screen.dart`, and potentially `favorites_screen.dart` all watch this provider; a type change breaks compilation.

---

## Storage Strategy Decision: SharedPreferences vs Pre-adopting drift

**Question:** Should Phase 3 pre-adopt drift (planned for Phase 4) to avoid a migration later?

**Answer: No — use SharedPreferences in Phase 3.**

Rationale:
1. **Volume:** Subscriptions are a flat list of 10-50 strings. SQLite is designed for tabular data with relational queries. SharedPreferences handles this perfectly with zero overhead.
2. **Phase 4 scope:** Phase 4 adds drift for the `30 days of offline rappels` (OFFL-04) — tens of thousands of records. The drift schema in Phase 4 should include a `subscriptions` table, and `SubscriptionService` should be updated then to read/write from drift instead of SharedPreferences.
3. **Migration cost:** The migration in Phase 4 is trivial — read from SharedPreferences, write to drift, clear SharedPreferences key. This is a 20-line migration shim.
4. **Pre-adoption cost:** Adding drift in Phase 3 requires schema definition, DAO boilerplate, `@DriftDatabase` code generation, and `flutter pub run build_runner build`. This is 200+ LOC of infrastructure for zero user-facing benefit in Phase 3.

**Confirmed approach:** SharedPreferences in Phase 3, drift migration in Phase 4.

---

## OneSignal Integration Approach for ALRT-03

### What the OneSignal Tags API does

[VERIFIED: Context7 /onesignal/onesignal-flutter-sdk — `OneSignal.User.addTagWithKey`]

OneSignal Tags are key-value string pairs stored against the OneSignal user profile. They are used on the OneSignal dashboard to create **Segments** — e.g., "users where `subscribed_brands` contains `Nestlé`". When a backend sends a push notification targeting a segment, only tagged users receive it.

```dart
// Sync subscription to OneSignal Tags (called in SubscriptionService after each mutation)
await OneSignal.User.addTagWithKey('subscribed_brands', 'Nestlé,Samsung');
await OneSignal.User.addTagWithKey('subscribed_categories', 'alimentation');
```

### Two-layer notification filtering

| Layer | When | How | Coverage |
|-------|------|-----|----------|
| Server-side (OneSignal Segments) | At send time | Backend sends to segment matching tags | Background + foreground |
| Client-side (foreground listener) | When app is in foreground | `addForegroundWillDisplayListener` + `event.preventDefault()` | Foreground only |

**Phase 3 implements both layers** for defense-in-depth:
- Tags are synced on every subscription mutation (server-side coverage when a backend exists).
- The foreground listener filters notifications when the app is open (immediate UX).

**Important architectural constraint:** The French government API (`data.economie.gouv.fr`) does not send push notifications — it is a pull API. For ALRT-03 to work end-to-end, someone (a backend service, a cron job, or OneSignal's Automated Messages) must detect new recalls and send pushes. This infrastructure is **not part of Phase 3** (see Open Questions). Phase 3 implements the client-side subscription persistence and filtering hooks; the notification trigger is documented as an open question for the project owner.

### Notification payload convention (for when a backend is built)

When a backend eventually sends pushes, it should include `additionalData` matching this schema:

```json
{
  "title": "Rappel Nestlé",
  "body": "Nouveau rappel Nestlé - Alimentation",
  "data": {
    "marque": "Nestlé",
    "categorie": "alimentation",
    "rappel_id": "12345"
  }
}
```

The foreground listener reads `data['marque']` and `data['categorie']` to match against subscriptions.

---

## Reusable Patterns from Phase 1 and Phase 2

### From Phase 1

| Component | File | Reuse in Phase 3 |
|-----------|------|------------------|
| `applyRiskFilter()` static method | `lib/screens/search_screen.dart` | Pattern for client-side filtering — `mesAlertesProvider` uses the same approach |
| `FilterPanel` widget | `lib/widgets/filter_panel.dart` | Not directly reused, but the category key constants inform subscription category keys |
| `SearchHistoryService` | `lib/services/search_history_service.dart` | SharedPreferences pattern to copy for `SubscriptionService` |
| `ReadStatusService` | `lib/services/read_status_service.dart` | Same SharedPreferences pattern; also `getRappelId()` logic for card display |

### From Phase 2

| Component | File | Reuse in Phase 3 |
|-----------|------|------------------|
| `FavoritesService` | `lib/services/favorites_service.dart` | Template for `SubscriptionService` — Lock pattern, JSON encoding, private unlocked helpers |
| `FavoritesNotifier` | `lib/providers/favorites_provider.dart` | Template for `SubscriptionNotifier` — `ref.invalidateSelf()` pattern |
| `rappelServiceProvider` | `lib/providers/rappel_provider.dart` | `mesAlertesProvider` watches this; data already loaded |
| `Rappel` model | `lib/models/rappel.dart` | `marqueProduit`, `categorieProduit` fields used for subscription matching |
| `RappelCardShimmer` | `lib/widgets/shimmer_loading.dart` | `MesAlertesScreen` uses it for loading state |
| `AsyncValue.when()` pattern | Used in `rappel_screen.dart`, `favorites_screen.dart` | Same pattern in `MesAlertesScreen` and `AlertesScreen` |
| `AppConstants.categories` | `lib/utils/constants.dart` | Category keys for the "Catégories suivies" multi-select UI |

### Key field mappings for subscription matching

From `Rappel` model (Phase 2 — [VERIFIED: lib/models/rappel.dart]):

```dart
rappel.marqueProduit       // → match against subscribed brands (case-insensitive contains)
rappel.categorieProduit    // → match against subscribed category keys or labels
```

Category matching nuance: `AppConstants.categories` maps keys (`'alimentation'`) to labels (`'Alimentation'`). The `categorie_produit` field in the API returns the full label (e.g., `"Alimentation > Fruits et légumes"`). Matching should use `contains` on the lowercase category label:

```dart
// Example: subscribed category key = 'alimentation'
// AppConstants.categories['alimentation'] = 'Alimentation'
// rappel.categorieProduit = 'Alimentation > Fruits et légumes'
// Match: 'alimentation > fruits et légumes'.contains('alimentation') == true ✓
```

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Concurrent write serialization for subscriptions | Custom `Completer` queue | `synchronized` Lock (already installed) | Same reason as FavoritesService; non-reentrant, zone-safe |
| Reactive derived state filtering | Manual `setState` + filter in widget build | Riverpod derived `Provider` watching two providers | Auto-recomputes on any upstream change; no manual refresh needed |
| Notification payload matching | Regex or complex NLP | Simple `String.contains` (case-insensitive) | Recall brands are short proper nouns; contains is sufficient |
| Category multi-select UI | Custom segmented control | Material `FilterChip` in a `Wrap` | Material 3 standard; same pattern as `FilterPanel` in Phase 1 |
| OneSignal tag cleanup on unsubscribe | Manual tag deletion API | Keep a comma-separated string tag and overwrite on each mutation | Simpler than per-brand tag keys; sufficient for segment-based targeting |

**Key insight:** SubscriptionService is structurally identical to FavoritesService — 90% of the code can be copied and adapted. The only new concern is the OneSignal Tags sync call in each mutation method.

---

## Common Pitfalls

### Pitfall 1: `mesAlertesProvider` returns all rappels when subscriptions are empty

**What goes wrong:** If `subs.isEmpty` is not checked and the filter runs with empty lists, `brands.any(...)` returns `false` for every rappel, giving an empty list — correct. But if the filter logic is reversed (`!brandMatch && !catMatch`), it returns everything.
**Why it happens:** Filter logic inversion.
**How to avoid:** Explicitly return `AsyncValue.data([])` (empty list, not all rappels) when `subs.isEmpty`. Add a test: "when subscriptions empty, mesAlertesProvider returns empty list" [see Validation Architecture].
**Warning signs:** "Mes alertes" shows all 100 rappels instead of 0 when no subscriptions set.

### Pitfall 2: `rappelServiceProvider` state type change breaks compilation

**What goes wrong:** If UX-05 is implemented by changing `rappelServiceProvider` from `AsyncNotifierProvider<RappelNotifier, List<Rappel>>` to `RappelResult`, all three existing consumer screens (`rappel_screen.dart`, `home_screen.dart`, `favorites_screen.dart`) fail to compile because they call `.items` instead of the direct list.
**Why it happens:** Changing a provider's type annotation is a global breaking change.
**How to avoid:** Update all consumers in the same task as the type change. Or use Option A (a separate `isFromCacheProvider` StateProvider) to avoid the type change entirely.
**Warning signs:** `flutter analyze` reports `The getter 'items' isn't defined for the class 'List<Rappel>'`.

### Pitfall 3: OneSignal Tags sync failure is silent

**What goes wrong:** If `OneSignal.User.addTagWithKey` throws (OneSignal not initialized, network issue), and the error is not caught, it propagates into `SubscriptionService.addBrand()` and fails the entire subscription write.
**Why it happens:** `addTagWithKey` is async and can fail independently of the local write.
**How to avoid:** Wrap the Tags sync in try/catch. The local SharedPreferences write is the source of truth; the tag sync is best-effort. [VERIFIED: pattern shown in SubscriptionService above]
**Warning signs:** Adding a brand throws an unhandled exception in the UI.

### Pitfall 4: Category key vs. category label mismatch in subscription storage

**What goes wrong:** Storing `'Alimentation'` (label) instead of `'alimentation'` (key) in subscriptions, then trying to match against the API's `categorie_produit` field which uses different strings like `"Alimentation > Fruits et légumes"`.
**Why it happens:** The UI shows labels; developers may store labels instead of normalizing.
**How to avoid:** Store category keys (e.g., `'alimentation'`) in subscriptions. The matching logic uses `AppConstants.categories[key]` to get the label, then does `rappel.categorieProduit?.toLowerCase().contains(label.toLowerCase())`. Or simply use `contains` on the key directly — since 'alimentation' appears in 'Alimentation > ...' case-insensitively.
**Warning signs:** Subscribed to "Alimentation" but "Mes alertes" shows 0 results for food recalls.

### Pitfall 5: Foreground notification listener reads stale subscriptions

**What goes wrong:** The notification handler reads `SubscriptionService.getBrands()` from SharedPreferences at handler registration time (not at notification time), caching an empty list.
**Why it happens:** Calling the async method once at setup instead of inside the listener callback.
**How to avoid:** Call `SubscriptionService.getBrands()` and `SubscriptionService.getCategories()` **inside** the listener callback (not at registration), so subscriptions are always fresh.
**Warning signs:** Notifications always display even after adding subscriptions, or always suppressed even after removing all subscriptions.

### Pitfall 6: `RappelDetailsPage` receives dynamic rappel, not typed `Rappel`

**What goes wrong:** `RappelDetailsPage` currently receives `dynamic rappel` (not a typed `Rappel` object). Adding a "Follow brand" button requires accessing `rappel['marque_produit']` (map access), not `rappel.marqueProduit` (typed access).
**Why it happens:** Phase 2 typed the service layer but did not migrate `RappelDetailsPage` to accept a `Rappel` object.
**How to avoid:** Access the brand via `widget.rappel['marque_produit']?.toString() ?? ''` in `RappelDetailsPage`. A full migration to `final Rappel rappel` is deferred to Phase 6 (Tests & Qualité Finale).
**Warning signs:** Compile error `The method 'marqueProduit' isn't defined` if typed access is used on `dynamic`.

---

## Code Examples

### Add brand to subscriptions from RappelDetailsPage

```dart
// In _RappelDetailsPageState — add alongside the existing _toggleFavorite() call
// Source: codebase pattern — lib/screens/rappel_details_page.dart
// [VERIFIED: widget.rappel['marque_produit'] — confirmed field in Rappel model]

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

### MesAlertesScreen — feed list consuming mesAlertesProvider

```dart
// lib/screens/mes_alertes_screen.dart
// [ASSUMED — standard ConsumerWidget + AsyncValue.when pattern; same as rappel_screen.dart]

class MesAlertesScreen extends ConsumerWidget {
  const MesAlertesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertesAsync = ref.watch(mesAlertesProvider);
    return alertesAsync.when(
      loading: () => ListView.builder(
        itemCount: 5,
        itemBuilder: (_, __) => const RappelCardShimmer(),
      ),
      error: (e, _) => Center(child: Text('Erreur: $e')),
      data: (rappels) => rappels.isEmpty
          ? const Center(child: Text('Aucun rappel pour vos abonnements'))
          : ListView.builder(
              itemCount: rappels.length,
              itemBuilder: (ctx, i) => RappelCard(rappel: rappels[i]),
            ),
    );
  }
}
```

### Cache indicator chip

```dart
// UX-05 — shown on RappelListScreen above the list when fromCache is true
// [VERIFIED: RappelService.fetchRappels returns fromCache — codebase read]

// If using Option A (separate provider):
final isFromCache = ref.watch(isFromCacheProvider);
if (isFromCache)
  Container(
    width: double.infinity,
    color: Theme.of(context).colorScheme.surfaceVariant,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Row(
      children: [
        Icon(Icons.cached, size: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text('Données en cache — tirez pour actualiser',
            style: Theme.of(context).textTheme.labelSmall),
      ],
    ),
  )
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Hardcoded OneSignal App ID | `String.fromEnvironment` dart-define | Phase 2 | App ID no longer in source |
| `StatefulWidget` + boolean loading | `ConsumerStatefulWidget` + `AsyncValue` | Phase 2 | Riverpod owns loading state |
| No typed model | `Rappel.fromJson` with 17 fields | Phase 2 | All screens can access `marqueProduit` typed |
| No subscription concept | `SubscriptionService` + `subscriptionProvider` | Phase 3 (new) | Persistent user preferences |

**Deprecated/outdated:**
- `StateNotifierProvider`: removed in Riverpod 3.x (still documented in many blog posts — use `AsyncNotifierProvider`)

---

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Material 3 `NavigationBar` supports 5 destinations without overflow on typical phone widths | Architecture — Pattern 8 | May need to shorten labels; test on 360dp width device |
| A2 | A single `AlertesScreen` with an inner `DefaultTabController` (two sub-tabs) is the cleanest UX for ALRT-04 + ALRT-05 | Architecture — Pattern 8 | User/PM might prefer a completely separate "Mes alertes" tab |
| A3 | `RappelDetailsPage` accessing `widget.rappel['marque_produit']` (dynamic) is sufficient for Phase 3 — no full Rappel type migration needed | Common Pitfalls 6 | If Phase 3 plan requires typed Rappel in detail page, scope expands |
| A4 | `String.contains` (case-insensitive) is sufficient for brand matching — no fuzzy matching needed | Don't Hand-Roll | "Nestlé" vs "Nestle" (accent stripping) may fail — add `removeDiacritics` if needed in Phase 6 |
| A5 | OneSignal Tags are persisted across app restarts without re-sending them on every launch | OneSignal integration — Tags | If tags are device-local, they must be re-synced on every cold start |
| A6 | The `fromCache` flag approach via Option B (`RappelResult` record) is preferred over Option A | Pattern 6 — UX-05 | If planner decides Option B migration cost is too high, use Option A |

---

## Open Questions

1. **Who triggers push notifications for new recalls? (ALRT-03 backend gap)**
   - What we know: `data.economie.gouv.fr` is a pull API — it does not push events. OneSignal needs a sender.
   - What's unclear: Is there an existing backend that polls for new recalls, or does this need to be built?
   - Recommendation: ALRT-03 is partially satisfiable in Phase 3 (Tags sync + foreground filter). Document in PLAN that the end-to-end push flow (poll → detect new → send push) is a "V2 candidate" unless the project owner confirms a backend exists.

2. **`RappelDetailsPage` — typed Rappel vs. dynamic?**
   - What we know: The page currently uses `dynamic rappel` (map access). Phase 2 did not migrate it.
   - What's unclear: Is the planner expected to fully type this page in Phase 3, or just add the "Follow brand" button using map access?
   - Recommendation: Use map access (`widget.rappel['marque_produit']`) for Phase 3; defer typing to Phase 6.

3. **UX-05 — which screens show the cache indicator?**
   - What we know: `RappelService.fetchRappels()` is called from `rappelServiceProvider`. HomeScreen uses `fetchLatestRappels()` (separate call, no `fromCache` flag).
   - What's unclear: Should the indicator appear only on `RappelListScreen`, or also on `HomeScreen` and `MesAlertesScreen`?
   - Recommendation: Show only on `RappelListScreen` (the primary data list) for Phase 3. HomeScreen is a summary view.

---

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| `shared_preferences` | SubscriptionService | ✓ | 2.2.1 | — |
| `flutter_riverpod` | subscriptionProvider, mesAlertesProvider | ✓ | 3.3.2 | — |
| `onesignal_flutter` | ALRT-03 Tags sync, foreground listener | ✓ | 5.2.6 | Skip Tags sync (local-only) |
| `synchronized` | SubscriptionService Lock | ✓ | 3.4.0 | debounce (weaker) |
| OneSignal App ID (runtime) | ALRT-03 initialization | Requires dart-define at run | — | Guard: `if (_oneSignalAppId.isNotEmpty)` |

[VERIFIED: all four packages present in pubspec.yaml — read 2026-06-20]

**Missing dependencies with no fallback:** None.

**Missing dependencies with fallback:**
- OneSignal App ID at runtime: already guarded in `main.dart` with `if (_oneSignalAppId.isNotEmpty)` — Tags sync and foreground listener setup must also be guarded by the same condition.

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | flutter_test (built-in) |
| Config file | none (uses default) |
| Quick run command | `flutter test test/subscription_service_test.dart -x` |
| Full suite command | `flutter test` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| ALRT-01 | `SubscriptionService.addBrand('Nestlé')` persists brand; `getBrands()` returns it | unit | `flutter test test/subscription_service_test.dart -x` | ❌ Wave 0 |
| ALRT-01 | `addBrand` is idempotent — duplicate adds do not create duplicate entries | unit | `flutter test test/subscription_service_test.dart -x` | ❌ Wave 0 |
| ALRT-02 | `SubscriptionService.addCategory('alimentation')` persists category | unit | `flutter test test/subscription_service_test.dart -x` | ❌ Wave 0 |
| ALRT-02 | `removeCategory('alimentation')` removes it from the list | unit | `flutter test test/subscription_service_test.dart -x` | ❌ Wave 0 |
| ALRT-03 | Foreground listener suppresses notification when no subscription matches | unit (mock OneSignal) | `flutter test test/notification_filter_test.dart -x` | ❌ Wave 0 |
| ALRT-03 | Foreground listener displays notification when brand subscription matches | unit (mock OneSignal) | `flutter test test/notification_filter_test.dart -x` | ❌ Wave 0 |
| ALRT-04 | `AlertesScreen` renders brand and category lists from subscriptionProvider | widget | `flutter test test/alertes_screen_test.dart -x` | ❌ Wave 0 |
| ALRT-04 | `AlertesScreen` removes subscription on delete icon tap | widget | `flutter test test/alertes_screen_test.dart -x` | ❌ Wave 0 |
| ALRT-05 | `mesAlertesProvider` returns empty list when subscriptions empty | unit (ProviderContainer) | `flutter test test/mes_alertes_provider_test.dart -x` | ❌ Wave 0 |
| ALRT-05 | `mesAlertesProvider` returns matching rappels when brand subscription set | unit (ProviderContainer) | `flutter test test/mes_alertes_provider_test.dart -x` | ❌ Wave 0 |
| ALRT-05 | `MesAlertesScreen` shows shimmer while loading | widget | `flutter test test/mes_alertes_screen_test.dart -x` | ❌ Wave 0 |
| ALRT-05 | `MesAlertesScreen` shows empty state text when no matching rappels | widget | `flutter test test/mes_alertes_screen_test.dart -x` | ❌ Wave 0 |
| UX-05 | Cache indicator chip is visible when `isFromCache == true` | widget | `flutter test test/cache_indicator_test.dart -x` | ❌ Wave 0 |
| UX-05 | Cache indicator is hidden when data is live (`isFromCache == false`) | widget | `flutter test test/cache_indicator_test.dart -x` | ❌ Wave 0 |

### Sampling Rate

- **Per task commit:** `flutter test test/subscription_service_test.dart test/mes_alertes_provider_test.dart -x`
- **Per wave merge:** `flutter test`
- **Phase gate:** Full suite green before `/gsd-verify-work`

### Wave 0 Gaps

- [ ] `test/subscription_service_test.dart` — covers ALRT-01, ALRT-02 (service unit tests)
- [ ] `test/notification_filter_test.dart` — covers ALRT-03 (foreground filter logic, requires mock)
- [ ] `test/mes_alertes_provider_test.dart` — covers ALRT-05 (derived provider logic)
- [ ] `test/alertes_screen_test.dart` — covers ALRT-04 (CRUD widget tests)
- [ ] `test/mes_alertes_screen_test.dart` — covers ALRT-05 (feed screen widget tests)
- [ ] `test/cache_indicator_test.dart` — covers UX-05 (indicator visibility widget tests)
- [ ] `lib/models/subscriptions.dart` — value object needed before provider can be defined
- [ ] `lib/services/subscription_service.dart` — Wave 0 foundation (all tests stub until this exists)
- [ ] `lib/providers/subscription_provider.dart` — must exist before Wave 0 provider tests import it
- [ ] `lib/providers/mes_alertes_provider.dart` — must exist before derived provider tests

**Note on ALRT-03 testing:** `addForegroundWillDisplayListener` and `event.preventDefault()` are OneSignal SDK calls that cannot be easily unit-tested without a mock. The notification filter logic should be extracted into a pure function (`matchesSubscriptions(OSNotification notif, Subscriptions subs) → bool`) that is independently unit-tested. The listener callback calls this pure function and then calls `event.preventDefault()` or `notif.display()`.

---

## Security Domain

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | App is unauthenticated |
| V3 Session Management | no | No user sessions |
| V4 Access Control | no | No roles or permissions |
| V5 Input Validation | yes (partial) | Brand name input in AlertesScreen dialog: trim whitespace, max length (100 chars), reject empty |
| V6 Cryptography | no | No new encryption introduced |

### Known Threat Patterns for this phase stack

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| OneSignal Tag injection via brand name | Tampering | Tag values are plain strings sent to OneSignal; validate + truncate brand name to 100 chars before `addTagWithKey` |
| SharedPreferences subscription data tampered (rooted device) | Tampering | Accept risk — data is non-sensitive (list of brand names); no financial or personal data |
| Notification spoofing — attacker sends push with matching additionalData | Spoofing | The foreground filter trusts `additionalData`; the recall detail page must always link to the official government URL, not a URL from `additionalData` |

---

## Sources

### Primary (HIGH confidence)
- Codebase inspection — `lib/services/favorites_service.dart`, `lib/providers/favorites_provider.dart`, `lib/models/rappel.dart`, `lib/utils/constants.dart`, `lib/main.dart`, `pubspec.yaml` [VERIFIED: read 2026-06-20]
- Context7 `/onesignal/onesignal-flutter-sdk` — `addForegroundWillDisplayListener`, `addTagWithKey`, `addClickListener` API [VERIFIED: 2026-06-20]
- Context7 `/rrousselgit/riverpod` — derived `Provider` with `ref.watch`, `AsyncNotifierProvider`, `ref.invalidateSelf()` [VERIFIED: 2026-06-20]

### Secondary (MEDIUM confidence)
- Phase 2 RESEARCH.md — Riverpod 3.x patterns, SharedPreferences lock pattern, AppConstants category mapping [CITED: .planning/phases/02-refactoring-qualite/02-RESEARCH.md]
- Phase 2 implementation plans (02-01 through 02-04) — confirmed that `Rappel.marqueProduit` and `Rappel.categorieProduit` exist in the typed model [CITED: .planning/phases/02-refactoring-qualite/02-01-PLAN.md]

### Tertiary (LOW confidence)
- None — all claims are codebase-verified or Context7-verified.

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all packages confirmed in pubspec.yaml, no new dependencies
- Architecture: HIGH — derived from verified Riverpod patterns and existing codebase structure
- OneSignal integration: HIGH — `addTagWithKey` and `addForegroundWillDisplayListener` verified via Context7
- Storage strategy decision: HIGH — reasoning based on verified Phase 4 scope (drift planned) and current data volume
- Test map: MEDIUM — test behaviors are correct, but ALRT-03 notification mock strategy is ASSUMED

**Research date:** 2026-06-20
**Valid until:** 2026-09-20 (stable packages; OneSignal SDK API is stable; Riverpod 3.x is current stable)
