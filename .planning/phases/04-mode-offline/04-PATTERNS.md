# Phase 4: Mode Offline - Pattern Map

**Mapped:** 2026-12-05
**Scope:** application code, tests, platform and build files (tables below)
**Analogs:** match quality per file below; gaps listed under "No Analog Found"

Package name in imports is `vigiconso` (one "l"), e.g. `import 'package:vigiconso/services/rappel_service.dart';`. The Android namespace is `com.example.vigilconso` (two "l"). No `CLAUDE.md` or project skills exist. Comments and UI strings are in French.

## File Classification

### Application code

| New/Modified File | Role | Data Flow | Closest Analog | Match |
|---|---|---|---|---|
| `lib/data/app_database.dart` (+ committed `.g.dart`) | store | CRUD | none (RESEARCH Patterns 1, 2) | none |
| `lib/data/local_rappel_store.dart` | service | CRUD | `lib/services/favorites_service.dart` | role-match |
| `lib/services/sync_service.dart` | service | batch | `lib/services/rappel_service.dart` | role-match |
| `lib/services/image_store.dart` (+ web stub, selector) | service | file-I/O | `lib/services/subscribe_to_newsletter.dart` + `notification_service_*.dart` (platform split only) | partial |
| `lib/services/background_sync.dart` (+ stub, selector) | service | event-driven | same platform split | partial |
| `lib/providers/connectivity_provider.dart` | provider | pub-sub | `lib/providers/subscription_provider.dart` | partial |
| `lib/providers/sync_provider.dart` (state + triggers) | provider | event-driven | `lib/providers/rappel_provider.dart` | role-match |
| `lib/widgets/sync_status_bar.dart` (replaces `cache_indicator.dart`) | component | request-response | `lib/widgets/cache_indicator.dart` | exact |
| `lib/widgets/offline_image.dart` | component | file-I/O | `_buildNetworkImageWithFallback` in `lib/widgets/rappel_card.dart` | role-match |
| D-16 date formatter (e.g. `lib/utils/date_utils.dart`) | utility | transform | `lib/utils/date_utils.dart`, `rappel_card.dart` `_timeAgo` | exact |
| D-08 first-launch empty state (widget) | component | request-response | `rappel_screen.dart` `_buildErrorState` | exact |
| GTIN normalisation, favorite key | utility | transform | `lib/utils/image_utils.dart` | role-match |
| `lib/services/rappel_service.dart` (modify: B1, offline fallback) | service | request-response | itself | - |
| `lib/services/favorites_service.dart` (modify: B3, image hooks) | service | CRUD | itself | - |
| `lib/models/rappel.dart` (modify: B4 `raw`) | model | transform | itself | - |
| `lib/providers/rappel_provider.dart` (modify) | provider | request-response | itself | - |
| `lib/providers/mes_alertes_provider.dart` (modify) | provider | request-response | itself | - |
| `lib/providers/favorites_provider.dart` (possibly) | provider | CRUD | itself | - |
| `lib/main.dart` (init, triggers, `initializeDateFormatting`) | config | event-driven | itself | - |
| `lib/utils/constants.dart` (possibly: export URLs) | config | - | itself | - |
| `lib/screens/home_screen.dart` | component | CRUD | itself | - |
| `lib/screens/rappel_screen.dart` | component | request-response | itself | - |
| `lib/screens/search_screen.dart` | component | request-response | itself | - |
| `lib/screens/barcode_scanner.dart` (B2, D-07 state enum) | component | request-response | itself; fetch moves to a service like `RappelService` | - |
| `lib/screens/favorites_screen.dart` | component | CRUD | itself | - |
| `lib/screens/rappel_details_page.dart` | component | CRUD | itself | - |
| `lib/screens/mes_alertes_screen.dart`, `alertes_screen.dart` | component | request-response | itself | - |
| `lib/widgets/rappel_card.dart` | component | file-I/O | itself | - |

### Tests

| New/Modified File | Data Flow | Closest Analog |
|---|---|---|
| `test/sync_service_test.dart` | batch | `test/phase3_gaps_test.dart` (MockClient) |
| `test/offline_fallback_test.dart` | request-response | `test/rappel_list_freshness_test.dart` |
| `test/scanner_offline_test.dart` | request-response | `test/rappel_list_freshness_test.dart` (`rappel_service_gtin_test.dart` is a placeholder, do not copy) |
| `test/offline_first_launch_test.dart` | request-response | `test/mes_alertes_screen_test.dart` |
| `test/image_store_test.dart` | file-I/O | none for temp dirs; structure from `test/favorites_race_test.dart` |
| `test/favorites_key_test.dart` | CRUD | `test/favorites_race_test.dart` |
| `test/sync_triggers_test.dart` | event-driven | `test/mes_alertes_provider_test.dart` |
| `test/sync_date_format_test.dart` | transform | `test/date_utils_test.dart` |
| `test/sync_status_bar_test.dart` | request-response | `test/cache_indicator_test.dart` |
| `test/helpers/*` (memory DB, fake connectivity) | - | none |
| Update: `cache_indicator_test.dart`, `rappel_list_freshness_test.dart`, `rappel_model_test.dart`, `home_screen_loading_test.dart`; delete placeholder `widget_test.dart` | - | themselves |

### Platform and build

| File | Role | Change |
|---|---|---|
| `android/settings.gradle.kts`, `android/gradle/wrapper/gradle-wrapper.properties`, `android/app/build.gradle.kts` | config | Wave 0 toolchain |
| `android/app/src/main/AndroidManifest.xml` | config | `INTERNET`, backup rules |
| `android/app/src/main/res/xml/` (data extraction + full backup rules) | config | new, no analog |
| `ios/Runner/Info.plist`, `AppDelegate.swift`, `project.pbxproj` | config | iOS 14, background modes (unverifiable here) |
| `web/sqlite3.wasm`, `web/drift_worker.js` | asset | new, from drift release |
| `pubspec.yaml` / `pubspec.lock` | config | add packages, remove `cached_network_image` |
| `.gitignore` | config | add `*.hprof` (`android/java_pid12160.hprof` is currently not ignored) |

## Pattern Assignments

### `lib/services/sync_service.dart` (service, batch)

**Analog:** `lib/services/rappel_service.dart`. Must have no Riverpod or `BuildContext` dependency (runs in the background isolate).

**Imports** (lines 1-5):
```dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/utils/constants.dart';
```

**HTTP call** (`fetchSubscribedRappels`). Use top-level `http.get` so tests can intercept with `http.runWithClient`:
```dart
final url = '${AppConstants.apiBaseUrl}/records?limit=100'
    '&order_by=date_publication%20desc'
    '&where=${Uri.encodeQueryComponent(where)}';

final response =
    await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
if (response.statusCode != 200) {
  throw Exception('Erreur API: ${response.statusCode}');
}
return List<dynamic>.from(jsonDecode(response.body)['results'] ?? []);
```
Differences: `/exports/json` returns a bare list, not `{'results': [...]}`. `AppConstants.apiBaseUrl` is the `espaces` dataset; the `gtin-trie` dataset URL is currently hard-coded in `barcode_scanner.dart` lines 141-145 and should move to `constants.dart`.

**Error handling:** `catch (e) { debugPrint('RappelService error: $e'); ... }`. For sync, return `false`, leave database and date untouched.

**Single-flight:** the existing "latest request" guard is in `rappel_provider.dart` lines 18-54; the existing lock is `static final _lock = Lock();` (`synchronized`) in `favorites_service.dart` line 7. Research asks for one shared in-progress `Future`.

---

### `lib/data/local_rappel_store.dart` (service, CRUD)

**Analog:** `lib/services/favorites_service.dart` (data access returning raw maps).
```dart
static Future<List<Map<String, dynamic>>> getFavorites() async {
  final prefs = await SharedPreferences.getInstance();
  final raw = prefs.getString(_key);
  if (raw == null) return [];
  final List decoded = jsonDecode(raw);
  return decoded.cast<Map<String, dynamic>>();
}
```
- Return `List<Map<String, dynamic>>` decoded from the `raw` column: screens read maps by API field name.
- Unlike this analog, make the store injectable (instance + Riverpod provider), not static, so widget tests can use a memory database.
- Reuse the existing filters, do not rewrite in SQL: `SearchScreen.applyRiskFilter` / `applyBrandFilter` / `applyReadFilter` (`search_screen.dart` lines 20-77) and `SubscriptionService.matchesSubscriptions(marque, categorie, brands, categories)` (`subscription_service.dart`, bottom).
- Local search must also apply `dateFrom` / `dateTo` (`FilterState.apiDateFrom` / `apiDateTo`, `filter_panel.dart` lines 31-54, format `YYYY-MM-DD`) and sort with `RappelService.parseDate`.
- Category equality uses `AppConstants.categoryApiValues[key]`, not `getCategoryFilter` (that one builds ODSQL).

---

### `lib/services/image_store.dart` and `background_sync.dart` (platform split)

**Analog:** `lib/services/subscribe_to_newsletter.dart` (entire file):
```dart
// Sélection automatique : stub web ou implémentation mobile selon la plateforme
export 'notification_service_web.dart'
    if (dart.library.io) 'notification_service_mobile.dart';
```
**Mobile implementation guard** (`notification_service_mobile.dart`). `dart.library.io` is also true on Windows desktop, so the platform check is required:
```dart
import 'dart:io' show Platform;

class NotificationService {
  static bool get _supported => Platform.isAndroid || Platform.isIOS;

  static void initialize(String appId) {
    if (!_supported) return;
    OneSignal.initialize(appId);
  }
```
**Stub** (`notification_service_web.dart`): same class and signatures, empty bodies.
```dart
class NotificationService {
  static void initialize(String appId) {}
  static bool isSubscribed() => false;
```
Image store runs on Windows too (no mobile guard); only the background task is Android/iOS.

Image URLs are always fetched through `ImageUtils.proxiedUrl(url)`; the file name hashes the original URL.

**Multi-URL parsing** to consolidate (duplicated in `rappel_card.dart` 201-219, `search_screen.dart` 421-439, `favorites_screen.dart` 28-40, `rappel_details_page.dart` `_extractImageUrls` at line 180). The retention set needs the same rule:
```dart
if (imagesData is String && imagesData.isNotEmpty) {
  final rawUrls = imagesData.split(RegExp(r'[,;|\s]+'));
  for (var url in rawUrls) {
    final trimmed = url.trim().replaceAll('"', '').replaceAll("'", "");
    if (trimmed.startsWith('http')) return trimmed;
  }
} else if (imagesData is List) { ... }
```

---

### `lib/widgets/offline_image.dart` (component, file-I/O)

**Analog:** `lib/widgets/rappel_card.dart` lines 221-261.
```dart
Widget _buildNetworkImageWithFallback(
  String url, {
  BoxFit fit = BoxFit.cover,
  Widget Function(BuildContext)? errorBuilder,
}) {
  final imageUrl = ImageUtils.proxiedUrl(url);
  return Image.network(
    imageUrl,
    fit: fit,
    loadingBuilder: ...,   // 24x24 CircularProgressIndicator(strokeWidth: 2)
    errorBuilder: (context, error, stackTrace) {
      if (errorBuilder != null) return errorBuilder(context);
      // Icons.image_not_supported_outlined + 'Image indisponible'
    },
  );
}
```
Keep `fit` and the `errorBuilder` parameter: each call site has its own placeholder.

**Call sites to replace:** `rappel_card.dart` 227; `home_screen.dart` 420 (`_categoryPlaceholder`); `search_screen.dart` 492 (also delete its `_proxiedUrl`, lines 442-445); `favorites_screen.dart` 70 (`_imagePlaceholder`); `rappel_details_page.dart` 353 (used at 212, 288, 304, includes full screen).

---

### `lib/widgets/sync_status_bar.dart` (component)

**Analog:** `lib/widgets/cache_indicator.dart` lines 5-32.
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
          Text('Données en cache — tirez pour actualiser',
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}
```
Keep the analog's testable shape (plain constructor values in the view, provider reading in the parent or a thin Consumer wrapper). Wrap long text in `Expanded`/`Flexible`.

**Placement (D-13):** current slot is `rappel_screen.dart` line 212 (between search bar and `Expanded`). Also home (`_buildLatestAlertsSection`, `home_screen.dart` line 272), search (`_buildBody`, line 941), Fil (`mes_alertes_screen.dart` lines 113-116, currently returns `PullToRefresh` directly, so wrap in `Column` + `Expanded`).

Removing `CacheIndicator` also touches `isFromCacheProvider` (`rappel_provider.dart` lines 12, 63-67).

---

### `lib/providers/sync_provider.dart`, `connectivity_provider.dart` (provider)

**Analog:** `lib/providers/subscription_provider.dart` (notifier + provider declaration).
```dart
class SubscriptionNotifier extends AsyncNotifier<Subscriptions> {
  @override
  Future<Subscriptions> build() async { ... }

  Future<void> addBrand(String brand) async {
    await SubscriptionService.addBrand(brand);
    ref.invalidateSelf();
  }
}

final subscriptionProvider =
    AsyncNotifierProvider<SubscriptionNotifier, Subscriptions>(
  SubscriptionNotifier.new,
);
```
Riverpod 3: use `Notifier`/`AsyncNotifier`; `StateProvider` only exists via `flutter_riverpod/legacy.dart`. No stream provider exists yet.

After a successful sync, invalidate the dependent providers (`alertesRappelsProvider`, home data, status) with the same `ref.invalidate` approach.

**Resume/lifecycle:** only existing example is `WidgetsBindingObserver` in `barcode_scanner.dart` lines 22-54 (add observer in `initState`, remove in `dispose`). Research recommends `AppLifecycleListener`.

**Trigger host:** `RappelConsoApp` is a `StatelessWidget` and `MainScreen` a plain `StatefulWidget`; a Consumer wrapper is needed, covering the onboarding path too (`main.dart` line 129).

---

### `lib/providers/rappel_provider.dart` and `rappel_service.dart` (offline fallback, D-18)

**Keep the stale-request guard** (`rappel_provider.dart` lines 40-54):
```dart
late final Future<List<Rappel>> request;
request = _fetch(categoryKey,
    forceRefresh: forceRefresh,
    isStale: () => !identical(_latest, request));
_latest = request;
state = const AsyncValue.loading();
final next = await AsyncValue.guard(() => request);
if (identical(_latest, request)) state = next;
```
**Keep the result shape** of `fetchRappels`: `{'results', 'fromCache', 'apiError'}` or `{'error'}`.

**Current fallback to rework** (non-200 branch and `catch`):
```dart
final cached = await _getCachedAnyAge(cacheKey);
if (cached != null) {
  return {'results': cached, 'fromCache': true, 'apiError': true};
}
```
- B1: this returns the unfiltered category cache even when `searchQuery` is set; also remove `libelle_produit` and `nom_marque` from the search clause.
- The planner must set the order between this SharedPreferences cache and the drift fallback.
- Observed beyond B1-B4: the 5-minute cache early return checks only `searchQuery.isEmpty`, so a filter-only search can ignore `dateFrom`/`dateTo`.
- `fetchLatestRappels` swallows errors and returns `[]`; `fetchSubscribedRappels` throws. Fallbacks go in the caller or in these methods accordingly.

**Fil** (`mes_alertes_provider.dart` lines 12-19): add the fallback inside `alertesRappelsProvider`; `mesAlertesProvider` already re-filters with `matchesSubscriptions` and is overridden by existing tests, so keep both names and types.

---

### `lib/models/rappel.dart` (B4)

Current `fromJson` casts to `Map<String, dynamic>` and `toJson` rebuilds 17 keys. Add `raw` and return it from `toJson`. Constraints:
- Keep the `const` constructor with `raw` optional: tests use `const Rappel(id: 1, libelle: ..., marqueProduit: ...)`. When `raw` is empty, `toJson` must still build the field map.
- `fromJson` substitutes `libelle` (from `modeles_ou_references` or 'Produit inconnu') and `id` 0. Returning `raw` changes what `toJson()['libelle']` yields, and `ReadStatusService.getRappelId` keys on `libelle`. Preserve those substitutions so read state is not lost.

---

### Favorite key (B3)

**Existing expression** (repeated six times in `favorites_service.dart`):
```dart
final id = rappel['id']?.toString() ??
           rappel['lien_vers_la_fiche_rappel']?.toString() ??
           rappel['libelle']?.toString() ?? '';
```
Extract to one static function, treating `0` as absent. **Wrong callers to fix:**
```dart
// rappel_details_page.dart lines 43 and 56
final id = widget.rappel['reference_fiche'] ?? widget.rappel['libelle'] ?? '';
// favorites_screen.dart line 45
final id = rappel['reference_fiche'] ?? rappel['libelle'] ?? '';
// favorites_screen.dart line 186
await FavoritesService.removeFavorite(f['reference_fiche'] ?? f['libelle'] ?? '');
```
Writes stay inside `_lock.synchronized`; the lock is non-reentrant (lines 51-53). Start image downloads (D-19) outside the lock.

`ReadStatusService.getRappelId` and `applyReadFilter` use a different key. Leave them unchanged.

---

### `lib/screens/barcode_scanner.dart` (B2, D-07)

**Current query** (lines 141-149), interpolating scanned text raw:
```dart
final encodedWhere = Uri.encodeQueryComponent('gtin="$barcode"');
...
final response = await http.get(Uri.parse(apiUrl)).timeout(const Duration(seconds: 10));
```
**Current state detection to replace** (lines 229-272): colour and icon derive from `_scanResult.contains('ATTENTION')` / `contains('✅')`. Use a state enum (recalled / clear / incomplete / error). No enum-state analog exists. "clear" only after HTTP 200 with empty results for a numeric GTIN; incomplete uses the existing grey style. Normalise the GTIN (digits only, strip leading zeros) both online and in the local lookup, and reject non-numeric QR content. Add `if (!mounted) return;` after new awaits (as at line 89). Move lookup into an injectable service so the widget test does not need the camera.

---

### Screens: local patterns to preserve

**`home_screen.dart` `_loadLatestRappels`** (lines 67-86): after loading it runs `_countNewAlerts`, `_saveLastSeenDate`, `getUnreadCount`, `_startAutoScroll`. DB-first plus sync refresh will run this more than once; `_saveLastSeenDate` would then zero the "new alerts" count on the second pass. Pull-to-refresh (line 155) and "Rafraichir" (line 281) force a sync (D-12).

**`rappel_screen.dart`** (lines 68-76): cards stay transparent until the animation runs.
```dart
await ref.read(rappelServiceProvider.notifier).refresh(
  categoryKey: widget.categoryKey,
  forceRefresh: forceRefresh,
);
if (mounted) _staggerController.forward(from: 0);
```

**`search_screen.dart`:** two near-identical flows, `_applyFiltersAndSearch` (190-241) and `_performSearch` (270-320). Add the offline fallback in one shared helper. It is a plain `StatefulWidget`; reading providers means converting to `ConsumerStatefulWidget` (as `RappelListScreen`, lines 14-31), with static filter methods kept on `SearchScreen`. `_buildErrorState` is at line 1125, result count header at 1155 (place for "limité aux 30 derniers jours").

**`favorites_screen.dart` / details:** `pdfUrl` and official page buttons are in `_buildStickyActionBar` (details, about line 425); disable or explain offline using `onPressed: condition ? null : handler`, already used there.

---

### `lib/main.dart`

Existing order: `ensureInitialized` (17), guarded OneSignal init (21-35), prefs (37), awaited `NotificationService.subscribe()` on first launch (40-44), `runApp(ProviderScope(...))` (49-53). Add `initializeDateFormatting('fr_FR')` and background registration before `runApp`; start the sync after it, never awaited. Guard anything that fails under `flutter test`, as line 21 does:
```dart
if (_oneSignalAppId.isNotEmpty) {
```

---

### D-16 formatter

**Analog:** `lib/utils/date_utils.dart` (static-only class with private constructor) and `rappel_card.dart` lines 264-270:
```dart
String _timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'il y a ${diff.inHours} h';
  ...
}
```
Inject `now`, convert UTC to local. Flutter also exports a `DateUtils` from material, so watch for the name clash in widgets.

## Shared Patterns

### Colours and layout
Use `Theme.of(context).colorScheme` (`cs`); `withValues(alpha:)` for opacity.

### Empty / error state with retry
**Source:** `rappel_screen.dart` lines 319-357. **Apply to:** D-08 screen and sync failure.
```dart
Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(color: colorScheme.errorContainer, shape: BoxShape.circle),
  child: Icon(Icons.wifi_off_rounded, size: 48, color: colorScheme.onErrorContainer),
),
// title 18/w700, body 13 onSurfaceVariant
FilledButton.icon(
  onPressed: _loadRappels,
  icon: const Icon(Icons.refresh),
  label: const Text('Réessayer'),
),
```

### Pull to refresh
**Source:** `lib/widgets/pull_to_refresh.dart`. **Apply to:** all lists with D-12. It works with mouse drag; home uses a bare `RefreshIndicator`. Empty content must stay scrollable (`mes_alertes_screen.dart` lines 100-105).

### Async safety
`if (mounted) setState(...)` / `if (!mounted) return;` after every await.

### Input sanitising
`searchQuery.replaceAll('"', '')` and `brand.replaceAll(RegExp(r'["\\]'), '')` before building ODSQL.

### Tests: HTTP
**Source:** `test/rappel_list_freshness_test.dart` lines 47-58.
```dart
SharedPreferences.setMockInitialValues({});
await http.runWithClient(
  () => RappelService.fetchRappels(categoryKey: 'all', newestFirst: newestFirst),
  () => MockClient((request) async {
    uri = request.url;
    return http.Response('{"results": []}', 200);
  }),
);
```
For non-ASCII bodies use `http.Response.bytes(utf8.encode(...), headers: {'content-type': 'application/json; charset=utf-8'})` (`phase3_gaps_test.dart`). A `MockClient` that throws simulates offline.

### Tests: provider overrides
```dart
ProviderScope(
  overrides: [rappelServiceProvider.overrideWith(() => spy)],
  child: const MaterialApp(home: RappelListScreen(...)),
)
```
Spy notifiers extend the real notifier and override `build`/`refresh`. New database, connectivity and image store providers must be overridable. Existing widget tests that mount these screens will need those overrides.

### Tests: timers
`test/home_screen_loading_test.dart` disposes the tree (`pumpWidget(const SizedBox())`) and pumps 20 s to drain timers.

## Planner Notes

- `.github/workflows/deploy.yml` runs only `flutter pub get` and `flutter build web` on push to main. `app_database.g.dart` must be committed (or a `build_runner` step added), and the two web assets committed.
- `MainScreen` uses an `IndexedStack`, so home, favorites, Fil and scanner screens can be built at startup; database providers are touched early.
- Two `MainActivity.kt` folders are tracked (`com/example/vigiconso` and `com/example/vigilconso`); the Gradle namespace is `vigilconso`. Check during the Wave 0 build.

## No Analog Found

Use RESEARCH.md patterns.

| File / concern | Reason |
|---|---|
| `lib/data/app_database.dart`, migrations baseline | No database or code generation in the project (RESEARCH Patterns 1, 2) |
| Background task dispatcher | No background execution exists (Pattern 4) |
| Connectivity stream and triggers | No stream-based code (Pattern 3) |
| Image file writing, retention, hashing | No file I/O exists (Pattern 5) |
| Drift/connectivity test helpers | None exist |
| Android backup XML, iOS background config, web wasm/worker | None exist |

## Metadata

**Analog search scope:** `lib/`, `test/`, `android/`, `ios/Runner/`, `web/`, `.github/workflows/`
**Files scanned:** tracked files in `lib/` and `test/`; analogs read in full or by targeted ranges
**Pattern extraction date:** 2026-12-05
