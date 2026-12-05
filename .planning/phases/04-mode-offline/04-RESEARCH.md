# Phase 4: Mode Offline - Research

**Researched:** 2026-12-05
**Domain:** Flutter offline-first storage, sync, background execution, offline images
**Confidence:** HIGH for API behaviour, codebase findings and package resolution; MEDIUM for background execution and web storage; LOW for anything iOS (cannot be built on this machine)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### Contenu hors ligne
- **D-01:** La première photo de chaque rappel des 30 derniers jours est disponible hors ligne (voir D-11 pour les conditions de téléchargement).
- **D-02:** Les favoris restent entièrement consultables hors ligne (texte et toutes les photos) tant qu'ils sont en favori, même au-delà de 30 jours.
- **D-03:** Les rappels de plus de 30 jours (hors favoris) et leurs photos sont purgés à chaque synchro.
- **D-04:** La synchro couvre toutes les catégories, pas seulement les catégories suivies.

#### Écrans sans réseau
- **D-05:** La recherche et les filtres fonctionnent sur la base locale, avec une mention claire que les résultats sont limités aux 30 derniers jours.
- **D-06:** L'accueil (derniers rappels) et le Fil des alertes se remplissent depuis la base locale.
- **D-07:** Le scanner cherche dans la base locale. Rappel trouvé : il s'affiche. Non trouvé : « Vérification incomplète hors ligne ». **Ne jamais afficher « produit non rappelé » hors ligne** (sécurité : les rappels de plus de 30 jours manquent).
- **D-08:** Premier lancement sans réseau (base vide) : écran explicatif « Connectez-vous une première fois pour télécharger les rappels », bouton Réessayer, synchro automatique au retour du réseau.

#### Synchronisation
- **D-09:** Synchro au lancement, au retour au premier plan, au retour du réseau, et en arrière-plan app fermée (Android surtout ; iOS décide du moment).
- **D-10:** Fréquence de la tâche de fond : toutes les 6 h.
- **D-11:** Le texte se synchronise sur tout réseau. En données mobiles, les vignettes ne sont pas préchargées : elles attendent le Wi-Fi ou leur premier affichage.
- **D-12:** « Tirer pour actualiser » force une synchro. La synchro de fond n'émet aucune notification (les alertes restent le push de la phase 3).

#### Indicateurs
- **D-13:** Date de dernière synchro sur l'accueil, la liste des rappels, la recherche et le Fil des alertes (ligne discrète).
- **D-14:** Hors ligne : un bandeau unique, évolution de `CacheIndicator`, du type « Hors ligne · données du 4 déc. à 14:30 ». En ligne, seule la ligne discrète reste.
- **D-15:** Synchro en cours : petit indicateur « Synchronisation… » non bloquant, données locales utilisables. Échec app ouverte : message et « Réessayer », date précédente conservée.
- **D-16:** Date relative (« il y a 12 min », « il y a 3 h ») puis absolue (« le 2 déc. à 14:30 ») au-delà de 24 h.

### Claude's Discretion
Aucune réponse « à vous de voir ». Les points suivants n'ont **pas été discutés** et reviennent à la recherche et au plan :
- Reprise des données existantes (favoris, abonnements, statut lu) : la recherche de phase 3 envisageait un transfert vers `drift` en phase 4. Aucune donnée utilisateur ne doit être perdue.
- Comportement sur web et Windows (la tâche de fond et la base locale n'y sont pas équivalentes).
- Choix des paquets (connectivité, tâche de fond, cache d'images) et schéma de la base.

### Deferred Ideas (OUT OF SCOPE)
- Notification locale après synchro de fond pour les nouveaux rappels suivis — écartée en phase 4.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| OFFL-01 | Consulter les rappels récents sans connexion | Local drift store with raw record JSON, offline image store, per-screen fallback table |
| OFFL-02 | Synchronisation automatique en arrière-plan | `SyncService` + `connectivity_plus` + lifecycle observer + `workmanager` |
| OFFL-03 | Indicateur avec date de dernière sync | `sync_state` table, sync status provider, evolved `CacheIndicator`, D-16 formatter |
| OFFL-04 | 30 derniers jours en base SQLite | `drift` schema, snapshot-replace sync over the `/exports/json` endpoint |
</phase_requirements>

## Project Constraints (from CLAUDE.md)

No `./CLAUDE.md`, `.claude/skills/` or `.agents/skills/` exists in the project [VERIFIED: filesystem]. Config: `commit_docs: true`, `nyquist_validation: true` (the orchestrator asked not to commit this research).

## Summary

The data volume is tiny: 260 recalls in the last 30 days, 362 GTIN rows, about 130 KB gzipped for the full-field export [VERIFIED: live API, 2026-12-05]. So the sync should not be incremental: download the whole 30-day window and replace the local table in one transaction. This handles new versions, withdrawals and the D-03 purge without extra logic. Use the `/exports/json` endpoint, which returns the whole window in one response; the `/records` endpoint would need pagination (max 100 per call, `offset + limit <= 10000`).

Four things found during research change the plan scope. (1) The Android toolchain in the repo is below the minimums of the installed Flutter 3.47.6 and of `connectivity_plus` 7.3.2, so a Wave 0 upgrade is needed. (2) The online search query references two fields that do not exist, so the API rejects it and the app falls back to an unfiltered cache. (3) The scanner sends barcodes as strings while the API stores integers, so a code with a leading zero returns "Aucun rappel" even when a recall exists. (4) Favorite status and removal use `libelle` as the key while add/toggle use `id`, which directly undermines D-02.

**Primary recommendation:** drift 2.35 + `connectivity_plus` + `workmanager` + a small pinned image file store; keep user data (favorites, subscriptions, read status, history, filters) in SharedPreferences so that no user-data migration is needed; screens stay online-first, with the drift snapshot as offline fallback and instant home content.

## Architectural Responsibility Map

All tiers are on-device; there is no backend of our own in this phase.

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| 30-day recall snapshot | Local database (drift) | Remote API | Source for all offline reads |
| Sync orchestration | Service layer (`SyncService`) | Background isolate | Same code must run in UI and background isolates, so no Riverpod/BuildContext dependency |
| Triggers (launch, resume, reconnect) | App shell (root widget/provider) | — | One place, not per screen |
| Periodic background run | OS scheduler (WorkManager / BGTaskScheduler) | — | Mobile only |
| Offline images | File system (app support dir) | HTTP | Pinned files, not an evictable cache |
| Connectivity / sync status | Riverpod provider | UI widgets | Single source for banner and date line |
| User data | SharedPreferences (unchanged) | — | Already local and works offline |

## Standard Stack

### Core
Versions resolved together against this project's lockfile with `flutter pub add` in a scratch copy (Flutter 3.47.6, Dart 3.13.5) [VERIFIED: pub resolution]. Resolution is verified; **an Android/iOS build with them is not**.

| Library | Version (published) | Purpose | Notes |
|---------|---------------------|---------|-------|
| drift | 2.35.4 (2026-11-08) | Typed SQLite | Required by roadmap |
| drift_flutter | 0.3.1 (2026-07-11) | `driftDatabase()` for native and web | |
| drift_dev (dev) | 2.35.3 | Code generation | |
| build_runner (dev) | 2.17.1 | Code generation | |
| path_provider | 2.1.6 | App support directory | |
| connectivity_plus | 7.3.2 (2026-10-01) | Network type and changes | Needs AGP >= 8.12.1, Gradle >= 8.13, Java 17, iOS 13 |
| workmanager | 0.10.10 (2026-09-07) | Periodic background task | Android minSdk 23; **iOS 14.0** |

### Supporting
| Library | Version | Purpose |
|---------|---------|---------|
| crypto | 3.0.8 | Stable file names from image URLs |

`sqlite3` 3.9.2 arrives transitively and bundles SQLite through Dart build hooks; prebuilt binaries are downloaded from GitHub at build time [CITED: pub.dev/packages/sqlite3, sqlite3 hook.md]. Do **not** add `sqlite3_flutter_libs` yourself (0.6.0+eol is an empty transitive stub) [VERIFIED: drift_flutter pubspec].

### Alternatives Considered
| Instead of | Could Use | Why not |
|------------|-----------|---------|
| Own pinned image store | `cached_network_image` 4.1.1 / `flutter_cache_manager` 3.5.0 | Defaults are 200 objects, 30-day staleness, files in the **temporary** directory [VERIFIED: package source], which breaks D-01/D-02. Making it pin files needs a custom Config and FileSystem, more work than a small store. `cached_network_image` is declared in pubspec but imported nowhere [VERIFIED: grep]; remove it |
| workmanager | background_fetch 2.0.1 | workmanager maps directly to a 6 h constrained periodic job (D-10) and is already the roadmap candidate |
| connectivity_plus | internet_connection_checker_plus | A failed sync already reveals "connected but no internet"; no extra probe needed |

**Installation:**
```bash
flutter pub add drift drift_flutter path_provider connectivity_plus workmanager crypto dev:drift_dev dev:build_runner
flutter pub remove cached_network_image
dart run build_runner build
```
The scratch resolution also moved `riverpod` 3.3.2 to 3.5.0 and changed about 60 lock entries; run the full test suite right after.

## Wave 0 Blocker: Android Toolchain

| Item | In repo | Required |
|------|---------|----------|
| AGP (`android/settings.gradle.kts`) | 8.9.1 | Flutter errors below 8.11.1; connectivity_plus needs 8.12.1 |
| Gradle wrapper | 8.11.1 | Flutter errors below 8.14.0 |
| Kotlin plugin | 2.1.0 | Flutter errors below 2.2.20 |
| Java | 17 configured in Flutter | 17 (OK) |
| `ndkVersion` | hard-coded 27.0.12077973 | Flutter default is 28.2.13676358 (installed); use `flutter.ndkVersion` |

[VERIFIED: repo files and Flutter's `DependencyVersionChecker.kt`; no build was run.] Recommended: AGP 8.12.1 or a later 8.x, Gradle 8.14.3 (already in the local Gradle cache), Kotlin 2.2.20. Flutter will warn that AGP < 9.0.1 and Gradle < 9.1 will be dropped; do not jump to AGP 9 in this phase. With Kotlin 2.2, replace `kotlinOptions { jvmTarget = ... }` in `app/build.gradle.kts` with `kotlin { compilerOptions { jvmTarget = ... } }` [CITED: Kotlin 2.2 API docs: kotlinOptions deprecated with error].

Wave 0 exit criterion: `flutter build apk --debug` succeeds **before** and **after** adding the new packages. The machine has 5.8 GB RAM and the repo holds JVM out-of-memory crash logs and a 1.2 GB heap dump (`android/java_pid12160.hprof`, untracked; never commit it). Plan for slow or failing builds and run no other heavy process during them.

## API Facts [VERIFIED: live calls 2026-12-05]

- `rappelconso-v2-gtin-espaces` (lists): one row per recall, **no `gtin` field**. `id` and `numero_fiche` are unique within the window.
- `rappelconso-v2-gtin-trie` (scanner): one row per (recall, GTIN), same `id` values, `gtin` typed **int**. Only 144 of the 260 recent recalls have any GTIN.
- So the sync needs two requests, joined on `id`:
  - `.../rappelconso-v2-gtin-espaces/exports/json?where=date_publication >= "YYYY-MM-DD"` (260 rows, ~130 KB gzipped)
  - `.../rappelconso-v2-gtin-trie/exports/json?select=id,gtin&where=date_publication >= "YYYY-MM-DD"` (13 KB)
- (Fallback if the second call is ever unwanted: the first `$`-segment of each `identification_produits` entry, when all digits, matched the trie GTINs exactly over the 30-day window. Use the trie dataset as primary: it is what the online scanner uses.)
- `/records`: `limit` max 100; `offset + limit <= 10000`. `/exports/json` has no such cap.
- Quota headers: 50 000 requests/day. CORS: `Access-Control-Allow-Origin: *`.
- `identification_produits` is a **List**; `liens_vers_les_images` is a `|`-separated String (0 images for 36 of 260, up to 6).
- Image sample: 38 KB direct, 31 KB through wsrv.nl. First images for 224 recalls is roughly 7-9 MB [ASSUMED: extrapolated from one sample].

## Existing Bugs That Affect This Phase

| # | Finding | Evidence | Recommendation |
|---|---------|----------|----------------|
| B1 | Online search fails: `libelle_produit` and `nom_marque` do not exist (`ODSQLError: Unknown field`). On non-200, `fetchRappels` returns the cached `all` list, ignoring the query | `rappel_service.dart` + live call | Remove the two fields (or use `search()` / `marque_produit`); never return the unfiltered cache for a search. Required for D-05 |
| B2 | Leading zeros: `gtin="0200837000000"` returns 0 rows, `gtin="200837000000"` returns 1. Scanner shows "Aucun rappel" | live call; field is int | Normalise (digits only, strip leading zeros) online **and** locally. Safety-critical |
| B3 | Favorites key mismatch: add/toggle key on `id`; `_checkFavoriteStatus` (details) and remove / "Tout supprimer" (favorites screen) pass `reference_fiche ?? libelle`. For records with an `id`, the heart never shows filled and removal does nothing | code reading | One `favoriteKey()` function used everywhere, with legacy fallback. Add a test first |
| B4 | `Rappel.fromJson`/`toJson` drop `sous_categorie_produit`, `distributeurs`, `identification_produits`, `temperature_conservation`, `description_complementaire_risque`, `numero_contact`, `modalites_de_compensation` and more. Lists, Fil and Favorites go through `toJson`, so the details page shows "Non spécifié" | `models/rappel.dart` | Keep the raw map in `Rappel` (`final Map<String,dynamic> raw`; `toJson` returns it). Fixes every screen at once |

Minor, optional: details page reads `conditionements` (typo); home card reads `categorie_de_produit`; `ios/Runner/Info.plist` has no `NSCameraUsageDescription`.

## Architecture Patterns

### System Diagram
```
launch / resume / reconnect / pull-to-refresh        OS scheduler (6 h, network required)
            \                                                 /
             +------------------> SyncService.sync() <-------+
                                      |
                  espaces export  +  trie export (id,gtin)
                                      |
                        validate (200, JSON list, non-empty)
                        fail -> keep DB and previous date, report error
                                      |
              one transaction: replace recalls + gtins, set lastSuccessAt
                                      |
              ImageStore: prefetch if Wi-Fi/ethernet; delete unreferenced files
                                      |
 screens: online -> API (current behaviour)    offline/API failure -> drift snapshot
          home   -> drift snapshot first, refreshed by sync
          favorites -> SharedPreferences + ImageStore
          banner/date <- syncStatusProvider (connectivity + sync_state)
```

### Recommended Project Structure
```
lib/data/        app_database.dart (+ .g.dart), local_rappel_store.dart
lib/services/    sync_service.dart, image_store.dart (+ web stub), background_sync.dart (+ stub)
lib/providers/   connectivity_provider.dart, sync_provider.dart
lib/widgets/     sync_status_bar.dart (evolves cache_indicator.dart), offline_image.dart
```

### Database Schema (schemaVersion 1)
| Table | Columns | Notes |
|-------|---------|-------|
| `recalls` | `id` INT PK, `datePublication` DATETIME (UTC), `categorie` TEXT, `marque` TEXT, `raw` TEXT | `raw` = full API record. Only index what is queried |
| `recall_gtins` | `gtin` TEXT, `recallId` INT; PK both; index on `gtin` | Normalised GTIN stored as TEXT |
| `sync_state` | `key` TEXT PK, `value` TEXT | `lastSuccessAt`, `lastStartedAt` |

About 260 rows: load them and filter in Dart with the existing `SearchScreen.applyRiskFilter` / `applyBrandFilter` / `applyReadFilter` and `SubscriptionService.matchesSubscriptions`. No FTS, no SQL search. For text search, match lowercased `libelle`, `modeles_ou_references`, `marque_produit`. For categories use equality with `AppConstants.categoryApiValues` (note `alimentation` online also matches sous-catégorie "aliment").

Generate the baseline with `dart run drift_dev make-migrations` so later schema changes are testable [CITED: drift.simonbinder.eu/migrations].

### Pattern 1: Opening the database
```dart
// Source: drift_flutter 0.3.1 DriftNativeOptions / DriftWebOptions
QueryExecutor openConnection() => driftDatabase(
      name: 'vigilconso',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
        setup: _pragmas, // top-level function, must capture nothing
      ),
      web: DriftWebOptions(
        sqlite3Wasm: Uri.parse('sqlite3.wasm'),    // relative: base href is /vigilconso/
        driftWorker: Uri.parse('drift_worker.js'),
      ),
    );

void _pragmas(CommonDatabase db) {
  db.execute('PRAGMA journal_mode=WAL;');
  db.execute('PRAGMA busy_timeout=5000;');
}
```
Do **not** set `shareAcrossIsolates` for the workmanager case: the background task runs in a separate Flutter engine, which drift states cannot share a `DriftIsolate` [CITED: drift isolates docs; drift_flutter source]. Each engine opens its own connection; WAL plus busy_timeout covers contention.

### Pattern 2: Snapshot replace
```dart
await db.transaction(() async {
  // skip if a sync that started later has already committed
  await db.delete(db.recallGtins).go();
  await db.delete(db.recalls).go();
  await db.batch((b) {
    b.insertAll(db.recalls, rows);
    b.insertAll(db.recallGtins, gtinRows, mode: InsertMode.insertOrIgnore);
  });
  await db.setState('lastSuccessAt', DateTime.now().toUtc().toIso8601String());
});
```
Fetch both responses **before** the transaction; if either fails, change nothing. Treat an empty recall list as a failure so a bad response cannot wipe the database.

### Pattern 3: Triggers
- Launch: fire after `runApp`, never await it in `main()`.
- Resume: `AppLifecycleListener(onResume:)`. Throttle automatic triggers (about 5 min since last success, matching the current cache TTL); pull-to-refresh always forces. Also re-read the database on resume, because a background write does not notify the UI engine's streams.
- Reconnect: `onConnectivityChanged` emits `List<ConnectivityResult>`; trigger on the transition from only `none` to anything else. Android delivers no events while the app is in background; iOS events may be noisy [CITED: pub.dev/packages/connectivity_plus]. Debounce.
- Single-flight: keep one in-progress `Future` and return it to concurrent callers.
- "Offline" for the banner = connectivity `none`, or the last sync/API call failed with a network error. Interface presence alone does not prove internet access.
- Wi-Fi gate (D-11): prefetch only if results contain `wifi` or `ethernet` and not `mobile`. A metered phone hotspot will count as Wi-Fi (accepted limit).

### Pattern 4: Background task
```dart
const syncTask = 'com.example.vigilconso.sync'; // same string for uniqueName and taskName

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    final db = AppDatabase();
    try {
      return await SyncService(db).sync(); // false => retry with backoff
    } finally {
      await db.close();
    }
  });
}

await Workmanager().initialize(callbackDispatcher);
await Workmanager().registerPeriodicTask(
  syncTask, syncTask,
  frequency: const Duration(hours: 6),
  constraints: Constraints(networkType: NetworkType.connected),
  existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
);
```
[VERIFIED: signature in workmanager 0.10.10 source]

- Guard with `!kIsWeb && (Platform.isAndroid || Platform.isIOS)`, using the same conditional-import approach as `NotificationService`.
- Android needs no extra native setup [CITED: flutter_workmanager docs/quickstart.mdx].
- iOS: deployment target 14.0 (project is 12.0); `UIBackgroundModes` `fetch`; `BGTaskSchedulerPermittedIdentifiers` containing the task id; in `AppDelegate`, `WorkmanagerPlugin.setPluginRegistrantCallback` and `WorkmanagerPlugin.registerPeriodicTask(withIdentifier:earliestBeginInSeconds: 21600)`. UIScene apps need registration in `didInitializeImplicitFlutterEngine` [CITED: same page; selector verified in workmanager_apple source].
- No notification from the task (D-12). Do not pass a `foregroundServiceConfig`. Do not initialise OneSignal there.
- If favorites are read in the background (for image retention), call `prefs.reload()` first.

### Pattern 5: Image store
- Directory: `getApplicationSupportDirectory()/rappel_images/`; file name = sha1 of the **original** URL; compute paths at runtime (never store absolute paths).
- `OfflineImage(url)` widget: local file exists -> `Image.file`; else download via `ImageUtils.proxiedUrl(url)`, save, show; else the existing placeholder. This implements "first display" of D-11. It replaces `Image.network` in `rappel_card`, `home_screen`, `search_screen` (which has its own `_proxiedUrl` duplicate), `favorites_screen`, `rappel_details_page`.
- Write to a temp file then rename; accept only status 200 with an `image/*` content type; limit concurrency (about 4).
- Retention set = first image of every recall in the DB, plus **all** images of every favorite. Delete everything else after each successful sync (D-03).
- On favoriting, download all of that recall's images immediately.
- Web: the stub is plain `Image.network`.
- Android: Auto Backup is capped at 25 MB and backups stop if exceeded [CITED: developer.android.com/identity/data/autobackup]. Exclude `rappel_images/` (and the rebuildable database) with `dataExtractionRules` and `fullBackupContent`, keeping SharedPreferences backed up. Do not use the cache directory instead: the OS may purge it.

### Per-screen Behaviour
| Screen | Online | Offline or request failed |
|--------|--------|---------------------------|
| Home | Latest 5 from DB, then updated by sync (API fallback if DB empty) | DB (`fetchLatestRappels` currently returns `[]` on error) |
| Rappel list | Existing API call | DB filtered by category |
| Search | Existing API call (fix B1); suggestions from API | DB + same filters + "limité aux 30 derniers jours"; suggestions from DB brands or none |
| Fil | Existing `fetchSubscribedRappels` | DB + `matchesSubscriptions` (currently throws) |
| Scanner | API (fix B2). "Aucun rappel" **only** after HTTP 200 | DB by GTIN; found -> show; else « Vérification incomplète hors ligne », neutral style |
| Favorites / details | SharedPreferences | Same, with local images; disable or explain external links and PDF |
| First launch, DB empty, offline | — | D-08 screen |

Why not DB-first for lists and search: online they currently reach back to 1 January of the previous year (100 items); the DB only has 30 days (one recall for "vêtements" in the current window), so DB-first would visibly shrink online results. See Open Question 1.

Scanner detail: the current UI picks colour and icon by testing whether the text contains `ATTENTION` or the green check mark. Replace this with an explicit state enum (recalled / clear / incomplete / error) so the offline case cannot render as "clear". A scanned QR code that is not a numeric GTIN must also not yield "clear".

### Existing Data (discretion): do not migrate
Keep `favorites`, `subscription_brands`, `subscription_categories`, `read_rappels`, `search_history`, `active_filters`, `last_seen_alert_date` where they are. They already work offline, the roadmap's "migration" is satisfied by the drift schema, and not moving them is the only zero-loss-by-construction option.

- Favorites saved from lists are lossy (B4). When online, optionally re-fetch by `id` (`where=id=N` or `id in (...)`) and enrich; never delete a favorite that is not returned.
- Very old favorites may lack `id`; the key function must fall back (`lien_vers_la_fiche_rappel`, then `libelle`). `Rappel.fromJson` assigns `id = 0` to these and `toJson` writes it back, so treat 0 as absent.
- Read-status ids are effectively `libelle` (25 of 260 recent rows share a libelle). Changing the key would lose read state; leave it.
- Old API caches `cached_rappels_v4_*` / `last_fetch_v4_*`: remove only after the first successful sync, or keep them while `fetchRappels` still writes them. Do not use them to seed the DB.

### Web and Windows (discretion)
| Capability | Android | iOS | Windows | Web |
|------------|---------|-----|---------|-----|
| drift snapshot | yes | yes | yes | yes (WASM) |
| Launch/resume/reconnect sync | yes | yes | yes | yes |
| Background task | yes | best effort | no | no |
| Offline images | yes | yes | yes | no |

Web is a real target: `.github/workflows/deploy.yml` publishes to GitHub Pages on **every push to main** [VERIFIED]. Requirements:
- Commit `web/sqlite3.wasm` and `web/drift_worker.js` from drift release `drift-2.35.4` (both assets exist) [VERIFIED: GitHub releases]; update them with drift.
- GitHub Pages cannot send COOP/COEP; drift then falls back to a slower storage implementation, which is fine here [CITED: drift.simonbinder.eu/platforms/web]. `sqlite3.wasm` must be served as `application/wasm` [ASSUMED that Pages does].
- Flutter no longer manages a caching service worker by default [CITED: docs.flutter.dev/platform-integration/web/faq], so reloading the web app with no network is not guaranteed. Do not add one; document web offline as "data stays usable in an already loaded tab".
- Everything importing `dart:io` or `workmanager` goes behind conditional imports.

### Anti-Patterns
- Incremental sync by date: misses new versions and withdrawals.
- Deleting before the download has succeeded.
- Storing only typed columns (loses fields, B4).
- Treating "no local match" or a failed request as "product not recalled".
- Reading connectivity once and assuming internet access.

## Don't Hand-Roll

| Problem | Use Instead |
|---------|-------------|
| SQL layer, migrations, web SQLite | drift / drift_flutter |
| Periodic scheduling, retries, reboot persistence | workmanager |
| Network change detection | connectivity_plus |
| URL hashing | crypto |
| Mutex | `synchronized` (already present) |

The image store is deliberately small custom code: the requirement is pinning with explicit retention, not caching.

## Common Pitfalls

1. **French dates throw.** `DateFormat('d MMM', 'fr_FR')` needs `initializeDateFormatting('fr_FR')` (not called anywhere now [VERIFIED: grep]), in `main()` and in tests. D-16: < 1 min "à l'instant" (wording to choose), < 60 min "il y a N min", < 24 h "il y a N h", else "le 2 déc. à 14:30". Store UTC, display local. Inject `now` for tests.
2. **Widget tests break** once screens touch drift or connectivity (MissingPluginException, pending timers). Make database, connectivity and image store overridable; use `NativeDatabase.memory()` with `closeStreamsSynchronously: true` [CITED: drift testing docs]. Screens such as `SearchScreen` and the scanner are not Consumer widgets today.
3. **Build hooks download SQLite** on first build and first `flutter test`; needs network and also affects CI.
4. **`isFromCacheProvider` / `CacheIndicator`** conflict with the new status bar (D-14 requires a single banner). Replace and update `cache_indicator_test.dart` and the freshness tests.
5. **Riverpod stale results:** `RappelNotifier` already guards request ordering; keep that guard when adding the DB fallback.
6. **Staleness beyond 30 days:** if sync fails for weeks, rows older than 30 days remain until the next success. Keep them; the banner date tells the user.
7. **`NotificationService.subscribe()` is awaited before `runApp`** on first launch; check the D-08 flow in airplane mode on a device.
8. **Android release network permission:** the main manifest declares no `INTERNET` permission (it may be merged from a plugin). Declare it explicitly.

## Runtime State Inventory

Not a rename phase. On-device state: SharedPreferences keys listed under "Existing Data" (no change); obsolete `*_v4_` caches (optional cleanup). New OS state: a persisted WorkManager job under a fixed unique name; renaming it later requires cancelling the old one.

## Environment Availability

| Dependency | Available | Version | Note |
|------------|-----------|---------|------|
| Flutter / Dart | yes | 3.47.6 / 3.13.5 | |
| JDK (Flutter-configured) | yes | 17.0.2 | `java` on PATH is 1.8; irrelevant to Flutter |
| Android SDK | yes | 36 | Some licences not accepted (`flutter doctor --android-licenses`, user action) |
| Android NDK | yes | 27 and 28.2 | |
| Physical Android device | not detected at research time | — | Needed for airplane mode and background checks |
| Chrome, Visual Studio 2022 | yes | — | Web and Windows verification |
| macOS / Xcode | no (Windows host) | — | iOS cannot be built or verified here; connectivity_plus states Xcode 26.1.1+ |

**Blocking:** Android toolchain versions (see Wave 0). **No fallback:** iOS verification.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | flutter_test |
| Config file | none |
| Quick run | `flutter test test/<file>_test.dart` |
| Full suite | `flutter test` |

**Baseline (run 2026-12-05):** 136 passed, 3 skipped, 1 failed. The failure is the placeholder `test/widget_test.dart` counter test (TECH-13, phase 6). The phase gate is "no new failures", or delete that file in Wave 0.

### Requirements to Test Map
| Req | Behaviour | Type | File (all new: Wave 0) |
|-----|-----------|------|------------------------|
| OFFL-04 | Sync stores the 30-day window with all raw fields and GTINs | unit (MockClient, memory DB) | `test/sync_service_test.dart` |
| OFFL-04 | Purge on next sync; failed or empty response leaves data and date intact | unit | same |
| OFFL-04 | `since` date computation | unit | same |
| OFFL-01 | Offline list, search, Fil, home read from DB | unit + widget | `test/offline_fallback_test.dart` |
| OFFL-01 | Scanner: found; not found offline shows "incomplète" and never the "aucun rappel" text; leading-zero GTIN | widget + unit | `test/scanner_offline_test.dart` |
| OFFL-01 | D-08 empty-DB screen and retry | widget | `test/offline_first_launch_test.dart` |
| OFFL-01 | Retention set: favorites' images kept, others deleted | unit (temp dir) | `test/image_store_test.dart` |
| OFFL-01 | Favorite add / status / remove with and without `id`; legacy JSON still loads | unit | `test/favorites_key_test.dart` |
| OFFL-02 | Reconnect and resume trigger one sync; throttle; single-flight; force | unit (fake connectivity stream) | `test/sync_triggers_test.dart` |
| OFFL-02 | Mobile data: no image prefetch | unit | same |
| OFFL-03 | Relative/absolute formatter boundaries | unit | `test/sync_date_format_test.dart` |
| OFFL-03 | Banner offline / line online / syncing / failure with Réessayer, on the 4 screens | widget | `test/sync_status_bar_test.dart` |

Manual only (device):
1. Sync, enable airplane mode, kill and relaunch: lists, photos, favorites, search, scanner, date line (success criterion 1, 2).
2. Restore network with the app open: sync starts without action (criterion 3).
3. Background job on Android: `adb shell dumpsys jobscheduler | grep vigilconso` shows the job; force it with `adb shell cmd jobscheduler run -f com.example.vigilconso <jobId>`, then check the date after relaunch.
4. Install the new build **over** the previous one: favorites, subscriptions, read status preserved.
5. `flutter build web` served locally: database opens, no wasm/worker 404.
6. Row count after first sync matches the API `total_count` for the same `where` (criterion 4).

### Sampling Rate
- Per task: the targeted test file and `flutter analyze` on touched files.
- Per wave: `flutter test`.
- Phase gate: full suite, debug APK build, web build, manual list above.

### Wave 0 Gaps
- [ ] Android toolchain upgrade and proven APK build
- [ ] Dependencies, `build_runner`, `make-migrations` baseline
- [ ] Test helpers: memory database, fake connectivity, temp image directory, `initializeDateFormatting`
- [ ] Test files listed above

## Security Domain

| ASVS Category | Applies | Control |
|---------------|---------|---------|
| V2 / V3 / V4 | no | No accounts or sessions |
| V5 Input Validation | yes | Validate API payload types; digits-only GTIN before building the ODSQL clause (scanned content is untrusted and currently interpolated raw into `gtin="..."`); drift parameter binding |
| V6 Cryptography | no | Public data; sha1 only names files |
| V8/V9 Data and transport | yes | HTTPS only; app-private storage; backup exclusions |

| Threat | STRIDE | Mitigation |
|--------|--------|------------|
| Crafted QR content in ODSQL query | Tampering | Strip to digits, reject otherwise |
| Remote URL used as file name | Tampering | Hash the URL |
| Oversized or non-image download | DoS | Size cap, content-type check |
| False "not recalled" from stale/partial data | Safety | D-07 state enum and tests |

Public-data note: images go through the third-party proxy wsrv.nl (existing behaviour); prefetch increases that traffic.

## State of the Art

| Old | Current |
|-----|---------|
| `sqlite3_flutter_libs` for native SQLite | `sqlite3` 3.x build hooks; the libs package is end-of-life |
| Flutter default web service worker | App must provide its own |
| `kotlinOptions` | `compilerOptions` |

## Assumptions Log

| # | Claim | Risk if Wrong |
|---|-------|---------------|
| A1 | 30 days of first images is about 7-9 MB | Storage or data use higher than expected |
| A2 | GitHub Pages serves `.wasm` as `application/wasm` | Web database falls back or fails; check after deploy |
| A3 | Android build with the upgraded toolchain also works for existing plugins (OneSignal, mobile_scanner) | Extra Wave 0 work |
| A4 | The 30-day window stays in the low hundreds of rows | In-Dart filtering would need revisiting |
| A5 | Persisted WorkManager timing is acceptable under vendor battery restrictions | Background sync irregular on some devices; foreground triggers cover it |

## Open Questions (RESOLVED)

1. **Online data source for lists and search.** The roadmap says "cache BDD prioritaire"; CONTEXT D-05/D-06 describe offline behaviour. DB-first would cut online history to 30 days. Recommendation: online-first for list, search and Fil; DB-first for home. Confirm with the user if the roadmap wording is meant literally.
   - **RESOLVED (D-18, 2026-12-05):** online, list, search and Fil read the network first (full history) with the local DB as fallback; home reads the DB first. Implemented in 04-07 (RappelService), 04-11 (home), 04-12/04-13 (screens).
2. **Favorite photos on mobile data.** D-02 wants all photos offline; D-11 only restricts "vignettes" preload. Recommendation: download immediately when the user favorites (explicit action); back-fill pre-existing favorites on Wi-Fi only.
   - **RESOLVED (D-19, 2026-12-05):** photos of a favorite are downloaded as soon as it is added, even on mobile data (04-14); earlier favorites are back-filled on Wi-Fi (04-06), and old lossy favorites are enriched by id when online without ever deleting one (04-15).
3. **Bugs B1-B4.** Recommendation: include all four in this phase; each breaks an offline success path or a safety rule.
   - **RESOLVED (D-17, 2026-12-05):** all four fixed in this phase: B1 in 04-07, B2 in 04-08, B3 and B4 in 04-03.
4. **iOS.** Make the code and plist changes, mark iOS as unverified.
   - **RESOLVED (planning choice, no user decision needed):** iOS code and Info.plist/AppDelegate changes are made in 04-10; iOS cannot be built on this Windows host, so the 04-16 gate records iOS as **unverified**.
5. **Phase 3 is not closed** (verification gaps, device push test). The Fil changes here touch the same files; check `03-VERIFICATION.md` before planning.
   - **RESOLVED for planning (Phase 3 itself stays open):** phase 4 plans keep every Phase 3 code path unchanged: `alertesRappelsProvider` / `mesAlertesProvider` names and types (04-07, 04-12), the `_latest` stale-request guard (04-07, 04-12), `_followBrand` -> `subscriptionProvider.notifier.addBrand` on the details page (04-03, 04-14), and existing Phase 3 tests are kept green with `offlineTestOverrides()` (04-07, 04-12, 04-14). The Phase 3 verification gaps and device push test remain Phase 3 work.

## Sources

### Primary (HIGH)
- Live calls to data.economie.gouv.fr Explore v2.1 (both datasets)
- pub.dev API, scratch `flutter pub add` resolution, package sources in the pub cache (drift_flutter, workmanager, flutter_cache_manager, connectivity_plus)
- Project source; Flutter SDK `DependencyVersionChecker.kt`, `FlutterExtension.kt`; `flutter test` run
- https://drift.simonbinder.eu/setup/ , /isolates/ , /platforms/web/ , /testing/ , /migrations/
- https://github.com/simolus3/drift/releases , https://github.com/simolus3/sqlite3.dart/blob/main/sqlite3/doc/hook.md

### Secondary (MEDIUM)
- https://github.com/fluttercommunity/flutter_workmanager/blob/main/docs/quickstart.mdx (summarised fetch)
- https://pub.dev/packages/connectivity_plus , https://pub.dev/packages/sqlite3
- https://developer.android.com/identity/data/autobackup , https://docs.flutter.dev/platform-integration/web/faq , https://kotlinlang.org/docs/compatibility-guide-22.html (search summaries)

## Metadata
**Confidence:** stack HIGH (resolution) / build MEDIUM-LOW; architecture HIGH; pitfalls MEDIUM-HIGH.
**Valid until:** about 2027-01-04 (package versions move quickly).
