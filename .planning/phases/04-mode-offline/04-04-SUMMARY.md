---
phase: 04-mode-offline
plan: 04
subsystem: ui
tags: [sync-status, widgets, intl, offline]
requires: ["04-01"]
provides:
  - SyncStatus + SyncPhase (lib/models/sync_status.dart)
  - SyncDateFormat.format / absolute (lib/utils/sync_date_format.dart)
  - SyncStatusBar (lib/widgets/sync_status_bar.dart)
  - FirstLaunchOfflineView (lib/widgets/first_launch_offline_view.dart)
affects: [04-09, 04-11, 04-12, 04-13]
key-files:
  created:
    - lib/models/sync_status.dart
    - lib/utils/sync_date_format.dart
    - lib/widgets/sync_status_bar.dart
    - lib/widgets/first_launch_offline_view.dart
    - test/sync_date_format_test.dart
    - test/sync_status_bar_test.dart
    - test/offline_first_launch_test.dart
key-decisions:
  - "Precedence syncing > failed > offline > idle; failed+offline shows the single offline banner with Réessayer"
  - "needsFirstSync gated on noConnectivity so a failed sync on a connected device never shows D-08"
requirements-completed: [OFFL-03, OFFL-01]
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 04: SyncStatus, date formatter, indicator widgets Summary

Provider-free presentation layer for OFFL-03 and the D-08 empty state: SyncStatus value class, French relative/absolute date formatter (D-16), SyncStatusBar with strict precedence, and FirstLaunchOfflineView.

## Tasks
1. SyncStatus + SyncDateFormat with tests: 9270e54
2. SyncStatusBar + FirstLaunchOfflineView with tests: 85177b1

## Verification
- 12 + 11 tests pass (sync_date_format, sync_status_bar, offline_first_launch); flutter analyze clean on the four new lib files.
- Error text shown is fixed French wording only (T-04-13); the offline banner always shows the data date (T-04-12).

## Deviations from Plan
- Package name is `vigiconso` (not `vigilconso`) in test imports. No functional deviation.

## Self-Check: PASSED
