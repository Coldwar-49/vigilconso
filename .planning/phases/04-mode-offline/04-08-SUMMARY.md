---
phase: 04-mode-offline
plan: 08
subsystem: scanner
tags: [offline, barcode, gtin, safety]
requires: [04-02]
provides: [ScanLookupService, ScanOutcome, ScanResultView]
affects: [lib/screens/barcode_scanner.dart]
key-files:
  created: [lib/services/scan_lookup_service.dart, lib/widgets/scan_result_view.dart, test/scanner_offline_test.dart]
  modified: [lib/screens/barcode_scanner.dart]
decisions:
  - "ScanOutcome.clear a un seul chemin : HTTP 200 vide + aucune correspondance locale"
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 08: Scanner hors ligne Summary

Lookup de code-barres injectable : GTIN normalisé (B2, zéros de tête retirés), repli local hors ligne et résultat piloté par l'enum `ScanOutcome`, sans jamais afficher "Aucun rappel" hors ligne (D-07).

## Tasks
1. ScanLookupService + tests : commit 2baba8f
2. ScanResultView + refactor scanner (ConsumerStatefulWidget, cycle de vie caméra inchangé) : 1769561

## Deviations from Plan
None. Message d'erreur de scan rendu fixe (sans texte d'exception) selon T-04-27.

## Verification
test/scanner_offline_test.dart : 14/14. Suite complète : 249 OK, seul échec connu widget_test.dart (compteur). Analyzer propre.

## Self-Check: PASSED
