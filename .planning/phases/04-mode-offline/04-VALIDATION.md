---
phase: 4
slug: mode-offline
status: draft
nyquist_compliant: true
wave_0_complete: true
created: 2026-12-05
---

# Phase 4 — Validation Strategy

> Per-phase validation contract. Source: `04-RESEARCH.md`, "Validation Architecture".

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | flutter_test |
| **Config file** | none |
| **Quick run command** | `flutter test test/<file>_test.dart` |
| **Full suite command** | `flutter test` |
| **Baseline (2026-12-05)** | 136 passed, 3 skipped, 1 failed (placeholder `test/widget_test.dart`) |

---

## Sampling Rate

- **After every task commit:** targeted test file and `flutter analyze` on touched files
- **After every plan wave:** `flutter test`
- **Before `/gsd-verify-work`:** full suite with no new failures, debug APK build, web build, manual checks below

---

## Requirements to Test Map

Task IDs are assigned in the PLAN.md files. All test files below are new; existing tests updated with offline overrides (e.g. `rappel_list_freshness_test.dart`, `rappel_provider_test.dart`, `phase3_gaps_test.dart`) are covered by the full suite.

| Requirement | Behaviour | Test Type | File | Status |
|-------------|-----------|-----------|------|--------|
| OFFL-04 | Sync stores the 30-day window with all raw fields and GTINs | unit | `test/sync_service_test.dart` | ✅ green |
| OFFL-04 | Purge on next sync; failed or empty response leaves data and date intact; `since` date | unit | `test/sync_service_test.dart` | ✅ green |
| OFFL-01 | Offline list, search, Fil, home read from DB | unit + widget | `test/offline_fallback_test.dart` | ✅ green |
| OFFL-01 | Scanner found / not found offline never says "not recalled"; leading-zero GTIN | widget + unit | `test/scanner_offline_test.dart` | ✅ green |
| OFFL-01 | Empty-database screen and retry (D-08) | widget | `test/offline_first_launch_test.dart` | ✅ green |
| OFFL-01 | Favorites' images kept, others deleted | unit | `test/image_store_test.dart` | ✅ green |
| OFFL-01 | Favorite add / status / remove with and without `id`; legacy JSON loads | unit | `test/favorites_key_test.dart` | ✅ green |
| OFFL-02 | Reconnect and resume trigger one sync; throttle; single-flight; force; no image prefetch on mobile data | unit | `test/sync_triggers_test.dart` | ✅ green |
| OFFL-03 | Relative/absolute date formatter boundaries | unit | `test/sync_date_format_test.dart` | ✅ green |
| OFFL-03 | Offline banner, online line, syncing, failure with retry on the 4 screens | widget | `test/sync_status_bar_test.dart` | ✅ green |
| OFFL-04 | drift schema v1, migrations baseline | unit | `test/app_database_test.dart` | ✅ green |
| OFFL-01 | LocalRappelStore queries (category, search, subscribed, latest, suggestions) | unit | `test/local_rappel_store_test.dart` | ✅ green |
| OFFL-01 | GTIN normalisation (leading zeros) | unit | `test/gtin_test.dart` | ✅ green |
| OFFL-02 | Wi-Fi / mobile image prefetch policy (D-11) | unit | `test/network_policy_test.dart` | ✅ green |
| OFFL-02 | Android background job registration and run, no notification | unit | `test/background_sync_test.dart` | ✅ green |
| OFFL-04 | Live row count equals API `total_count` (LIVE_API=1) | integration | `test/sync_live_test.dart` | ✅ green |
| OFFL-01, OFFL-03 | Home reads DB first and shows sync date | widget | `test/home_offline_test.dart` | ✅ green |
| OFFL-01, OFFL-03 | List and Fil banner, 30-day mention, offline empty states, reportRequestSuccess only after a real HTTP 200 | widget + unit | `test/list_fil_status_test.dart` | ✅ green |
| OFFL-01 | Offline search with 30-day mention, neutral empty state (also within the 5-minute cache window) | widget | `test/search_offline_test.dart` | ✅ green |
| OFFL-01 | Favorite photos downloaded on add (D-19), offline details page | widget + unit | `test/favorites_offline_test.dart` | ✅ green |
| OFFL-01 | Lossy favorites enriched by id without loss, triggered by a real session sync | unit + provider | `test/favorites_enrichment_test.dart` | ✅ green |

---

## Wave 0 Requirements

- [x] Android toolchain upgrade and proven APK build
- [x] Dependencies, `build_runner`, `make-migrations` baseline
- [x] Test helpers: memory database, fake connectivity, temp image directory, `initializeDateFormatting`
- [x] Test files listed above

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Offline consultation after relaunch | OFFL-01, OFFL-03 | Needs a device | Sync, airplane mode, kill and relaunch: lists, photos, favorites, search, scanner, date line |
| Sync on reconnect | OFFL-02 | Needs real network | Restore network with the app open |
| Android background job | OFFL-02 | OS scheduler | `adb shell dumpsys jobscheduler`, then `adb shell cmd jobscheduler run -f com.example.vigilconso <jobId>`; check date after relaunch |
| Upgrade keeps user data | OFFL-01 | Needs previous install | Install over previous build: favorites, subscriptions, read status preserved |
| Web build opens database | OFFL-04 | Browser runtime | `flutter build web`, serve locally, no wasm/worker 404 |
| 30-day row count | OFFL-04 | Live API | Compare row count with API `total_count` for the same `where`  (auto: LIVE_API=1 green) |

iOS cannot be built on this machine and stays unverified.

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] No 3 consecutive tasks without automated verify
- [x] Wave 0 covers all missing references
- [x] No watch-mode flags
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** automated gate green 2026-12-06; device checks (04-16 Task 2) pending
