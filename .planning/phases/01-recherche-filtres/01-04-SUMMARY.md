---
phase: 1
plan: 4
subsystem: read-status
tags: [flutter, shared-preferences, badge, semantics, tdd]
dependency_graph:
  requires:
    - "01-01 (SearchScreen, RappelService)"
    - "01-02 (FilterPanel, _readIds placeholder)"
    - "01-03 (SearchHistoryService, suggestions overlay)"
  provides:
    - ReadStatusService (lib/services/read_status_service.dart)
    - Badge NON LU dans SearchScreen et RappelListScreen
    - Marquage automatique dans RappelDetailsPage
    - newAlertsNotifier câblé avec ReadStatusService.getUnreadCount
  affects:
    - lib/screens/rappel_details_page.dart
    - lib/screens/search_screen.dart
    - lib/screens/rappel_screen.dart
    - lib/screens/home_screen.dart
    - test/read_status_service_test.dart
tech_stack:
  added: []
  patterns:
    - SharedPreferences getStringList/setStringList for read IDs
    - Optimistic update: setState(() => _readIds = {..._readIds, id}) on card tap
    - _loadReadStatus() called after search results load (single SharedPreferences read)
    - getRappelId: reference_fiche ?? libelle ?? numero_fiche priority chain
key_files:
  created:
    - lib/services/read_status_service.dart
  modified:
    - lib/screens/rappel_details_page.dart
    - lib/screens/search_screen.dart
    - lib/screens/rappel_screen.dart
    - lib/screens/home_screen.dart
    - test/read_status_service_test.dart
metrics:
  duration: "25 minutes"
  completed: "2026-06-18"
  tasks_completed: 2
  tasks_total: 2
  files_created: 1
  files_modified: 5
requirements:
  - SRCH-07
---

# Phase 1 Plan 4: Statut lu/non-lu — Summary

ReadStatusService (SharedPreferences 'read_rappels'), badge NON LU dans SearchScreen et RappelListScreen avec optimistic update onTap, marquage automatique à l'ouverture de RappelDetailsPage, et newAlertsNotifier câblé avec le vrai compte de non-lus.

## Completed Tasks

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | ReadStatusService + 10 tests unitaires | ed4737d | lib/services/read_status_service.dart, test/read_status_service_test.dart |
| 2 | Badge NON LU + marquage auto + home_screen câblage | ed4737d | lib/screens/rappel_details_page.dart, lib/screens/search_screen.dart, lib/screens/rappel_screen.dart, lib/screens/home_screen.dart |

## Self-Check: PASSED

- `flutter test test/read_status_service_test.dart` : 10/10 PASSED
- `flutter test test/filter_logic_test.dart test/search_history_service_test.dart test/read_status_service_test.dart` : 35/35 PASSED
- `flutter analyze` : 0 new issues (9 pre-existing withOpacity deprecations in home_screen/rappel_details)
- Badge NON LU présent dans SearchScreen et RappelListScreen
- RappelDetailsPage appelle `_markAsRead()` dans initState
- home_screen.dart utilise `ReadStatusService.getUnreadCount`
- Optimistic update onTap dans les deux listes
- Semantics label dynamique (avec/sans ', non lu')
