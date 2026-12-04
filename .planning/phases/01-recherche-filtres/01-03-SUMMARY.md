---
phase: 1
plan: 3
subsystem: search-history-autocomplete
tags: [flutter, autocomplete, history, shared-preferences, debounce, tdd]
dependency_graph:
  requires:
    - "01-01 (SearchScreen, RappelService.fetchRappels)"
    - "01-02 (FilterPanel, _readIds, _applyFiltersAndSearch)"
  provides:
    - SearchHistoryService (lib/services/search_history_service.dart)
    - RappelService.fetchSuggestions() static (lib/services/rappel_service.dart)
    - SearchScreen idle state with search history display
    - SearchScreen suggestions overlay with 300ms debounce
  affects:
    - lib/screens/search_screen.dart (history + suggestions + _readIds made non-final for Plan 4)
    - lib/services/rappel_service.dart (fetchSuggestions added)
    - test/search_history_service_test.dart (stubs → 6 real tests)
    - test/search_screen_test.dart (stubs updated)
tech_stack:
  added: []
  patterns:
    - Timer debounce (300ms, cancelled on each keystroke)
    - RappelService.fetchSuggestions delegation (no raw http.get in screen)
    - SharedPreferences getStringList/setStringList for history
    - LIFO deduplication with max 10 cap
    - Inline clear confirmation with 3s auto-cancel Timer
    - Stack overlay for suggestions (Material elevation 4)
key_files:
  created:
    - lib/services/search_history_service.dart
  modified:
    - lib/services/rappel_service.dart
    - lib/screens/search_screen.dart
    - test/search_history_service_test.dart
    - test/search_screen_test.dart
decisions:
  - "_readIds changed from final to non-final (with prefer_final_fields suppression) — Plan 4 needs setState(() => _readIds = ids)"
  - "fetchSuggestions uses search(marque_produit) not like — like+group_by returns 0 results (VERIFIED API 2026-06-16)"
  - "_buildBody renamed to _resolveMainContent; new _buildBody wraps with Stack suggestions overlay"
  - "_showingHistory=false initially; set to true only on focus with empty field (avoids showing history on initialQuery search)"
metrics:
  duration: "20 minutes"
  completed: "2026-06-18"
  tasks_completed: 2
  tasks_total: 2
  files_created: 1
  files_modified: 4
requirements:
  - SRCH-02
  - SRCH-03
---

# Phase 1 Plan 3: Historique + Autocomplétion — Summary

SearchHistoryService (LIFO, max 10, déduplication), RappelService.fetchSuggestions (static, search(marque_produit), graceful degradation), et SearchScreen enrichi avec overlay suggestions (debounce 300ms) et liste historique dans idle state avec confirmation d'effacement inline 3s.

## Completed Tasks

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | SearchHistoryService + RappelService.fetchSuggestions + tests | e1c0a6f | lib/services/search_history_service.dart, lib/services/rappel_service.dart, test/search_history_service_test.dart |
| 2 | Overlay suggestions + historique dans SearchScreen | e1c0a6f | lib/screens/search_screen.dart, test/search_screen_test.dart |

## Deliverables

### SearchHistoryService (`lib/services/search_history_service.dart`)
- `getHistory()` — LIFO list from SharedPreferences 'search_history'
- `addToHistory(query)` — deduplicate, insert at head, cap at 10
- `clearHistory()` — remove key from SharedPreferences

### RappelService.fetchSuggestions (`lib/services/rappel_service.dart`)
- Static method — encapsulates `search(marque_produit,"<prefix>")` + `group_by` + `limit=8`
- Returns `[]` on error/timeout (graceful degradation)
- Sanitizes prefix: `trim().replaceAll('"', '')` (T-1-07 mitigation)

### SearchScreen (`lib/screens/search_screen.dart`)
- New state fields: `_debounce`, `_suggestions`, `_isFetchingSuggestions`, `_searchHistory`, `_showingHistory`, `_confirmingClearHistory`, `_clearConfirmTimer`
- `_onSearchChanged`: debounce 300ms for ≥2 chars, clears suggestions for <2
- `_fetchSuggestions`: delegates to `RappelService.fetchSuggestions` (no raw http in screen)
- `_loadHistory`: called in initState + after each search
- `_performSearch`: saves to history before search, clears suggestions
- `_buildBody` refactored: wraps `_resolveMainContent` in Stack with suggestions overlay
- `_buildIdleState` rewritten: shows history list (or empty state) with inline clear confirmation

### Tests (`test/search_history_service_test.dart`)
- 6 real tests (0 stubs): getHistory initial, LIFO, deduplication, max 10, empty/whitespace ignore, clearHistory

## Deviations from Plan

### Auto-fixed Issues

**1. prefer_final_fields lint on `_readIds`**
- **Found during:** flutter analyze
- **Issue:** `_readIds` changed from `final` to non-final (needed for Plan 4 `setState(() => _readIds = ids)`), causing prefer_final_fields warning
- **Fix:** Added `// ignore: prefer_final_fields` comment documenting Plan 4 dependency
- **Files modified:** lib/screens/search_screen.dart

## Self-Check: PASSED

- `flutter test test/search_history_service_test.dart` : 6/6 PASSED
- `flutter analyze lib/screens/search_screen.dart lib/services/search_history_service.dart lib/services/rappel_service.dart` : 0 issues
- `SearchHistoryService` exists with `search_history` key and `_maxHistory = 10`
- `RappelService.fetchSuggestions` static method added with `search(marque_produit)`
- `_debounce` present with `milliseconds: 300`
- `Effacer l'historique` and `Confirmer ?` present in SearchScreen
- `Icons.north_west` present (copy-to-field button)
- `RappelService.fetchSuggestions` called from SearchScreen (no raw http)
