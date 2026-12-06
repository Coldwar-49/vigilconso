---
phase: 04-mode-offline
plan: 10
subsystem: sync
tags: [workmanager, background, android, ios, backup]
requires: [04-06]
provides:
  - BackgroundSync.register (platform split, no-op on web/desktop)
  - runBackgroundSync (testable body)
  - Android backup exclusions, iOS background config
affects: [04-11, 04-16]
tech-stack:
  added: []
  patterns: [conditional export stub/mobile, Platform guard because dart.library.io is true on Windows]
key-files:
  created:
    - lib/services/background_sync.dart
    - lib/services/background_sync_mobile.dart
    - lib/services/background_sync_stub.dart
    - lib/services/background_sync_runner.dart
    - test/background_sync_test.dart
    - android/app/src/main/res/xml/data_extraction_rules.xml
    - android/app/src/main/res/xml/backup_rules.xml
  modified:
    - android/app/src/main/AndroidManifest.xml
    - ios/Runner/Info.plist
    - ios/Runner/AppDelegate.swift
    - ios/Runner.xcodeproj/project.pbxproj
key-decisions:
  - "runBackgroundSync awaits SyncResult.imagePrefetch (timeout 8 min, errors ignored) before closing its DB"
  - "iOS AppDelegate uses registerPeriodicTask(withIdentifier:earliestBeginInSeconds:) (the frequency: variant is deprecated in workmanager_apple 0.9.11); module is workmanager_apple"
  - "Task name com.example.vigilconso.sync is fixed; renaming it later requires cancelling the old job"
requirements-completed: [OFFL-02]
duration: ~15 min
completed: 2026-12-06
---

# Phase 4 Plan 10: Background sync Summary

Periodic 6 h WorkManager sync (network required, KEEP policy) with a testable runner that prefetches images on Wi-Fi only, plus Android backup exclusions and iOS BGTaskScheduler configuration.

## Tasks
1. Dart side: runner, dispatcher (vm:entry-point), register, stub. 5 tests pass, analyze clean. Commit 6934a9c.
2. Platform config: INTERNET permission, dataExtractionRules/fullBackupContent excluding rappel_images/ and vigilconso.sqlite(-wal/-shm); iOS UIBackgroundModes (fetch, processing), BGTaskSchedulerPermittedIdentifiers, AppDelegate registrant callback + periodic registration, deployment target 14.0 (3 places). XML well-formedness validated. Commit 7c952b1.

## Deviations from Plan
None, except the iOS Swift selector: the plan's `frequency:` form is deprecated in the installed plugin, so `earliestBeginInSeconds: 21600` was used (as the plan allowed).

## Notes / Unverified
- iOS changes are UNVERIFIED (Windows host, no Xcode build).
- APK build and device job check deferred to phase gate 04-16 (no Gradle build run here).
- `main.dart` must call `BackgroundSync.register()` in 04-11.
- No notification, no OneSignal, no foreground service (grep gate in test).

## Self-Check: PASSED
