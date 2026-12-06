---
phase: 04-mode-offline
plan: 05
subsystem: images
tags: [offline, image-store, riverpod, platform-split]
requires: [04-01]
provides: [ImageStore, imageStoreProvider, OfflineImage, ImageUtils.extractImageUrls, ImageUtils.firstImageUrl]
affects: [04-06, 04-10, 04-11, 04-13, 04-14]
key-files:
  created:
    - lib/services/image_store.dart
    - lib/services/image_store_io.dart
    - lib/services/image_store_web.dart
    - lib/services/image_store_provider.dart
    - lib/widgets/offline_image.dart
    - lib/widgets/local_image_io.dart
    - lib/widgets/local_image_web.dart
    - test/image_store_test.dart
  modified:
    - lib/utils/image_utils.dart
    - test/image_utils_test.dart
requirements: [OFFL-01]
completed: 2026-12-06
---

# Phase 4 Plan 05: Image store epingle et OfflineImage Summary

Stockage d'images epingle (dossier support de l'app, fichiers nommes sha1(url)) avec validation (200, image/*, 5 Mo), pool de concurrence, purge `retainOnly`, et widget `OfflineImage` (local, sinon telechargement au premier affichage, sinon placeholder).

## Commits
- cfb245d: ImageStore io/web, provider, ImageUtils.extractImageUrls/firstImageUrl
- 0e6ccbc: OfflineImage + tests

## Deviations from Plan
None. `loadingBuilder` param added to both `buildLocalImage` variants so the conditional import compiles on both platforms. Call sites (rappel_card, etc.) untouched, as planned.

## Verification
`flutter test test/image_store_test.dart test/image_utils_test.dart`: 17 tests pass; analyze clean on new files.

## Known Stubs
None (web ImageStore no-op is intentional).

## Self-Check: PASSED
