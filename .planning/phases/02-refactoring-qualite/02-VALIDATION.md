---
phase: 2
slug: refactoring-qualite
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-06-18
---

# Phase 2 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | flutter_test (built-in) |
| **Config file** | none (uses default) |
| **Quick run command** | `flutter test test/services_test.dart -x` |
| **Full suite command** | `flutter test` |
| **Estimated runtime** | ~30 seconds |

---

## Sampling Rate

- **After every task commit:** Run `flutter test test/services_test.dart -x`
- **After every plan wave:** Run `flutter test`
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 30 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-01-01 | 01 | 1 | TECH-01 | — | N/A | unit | `flutter test test/rappel_model_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-01-02 | 01 | 1 | TECH-03 | — | N/A | unit | `flutter test test/image_utils_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-01-03 | 01 | 1 | TECH-04 | — | N/A | unit | `flutter test test/date_utils_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-02-01 | 02 | 2 | TECH-02 | — | N/A | unit | `flutter test test/rappel_provider_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-02-02 | 02 | 2 | TECH-02 | — | N/A | unit | `flutter test test/favorites_provider_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-02-03 | 02 | 2 | TECH-05 | — | N/A | static | `grep -n "http\.get\|Uri\.parse" lib/screens/rappel_screen.dart` | manual | ⬜ pending |
| 02-03-01 | 03 | 2 | TECH-06 | — | N/A | unit | `flutter test test/rappel_service_gtin_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-03-02 | 03 | 2 | TECH-07 | T-02-01 | Validates name/email/message server-side | unit | `flutter test test/contact_service_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-03-03 | 03 | 2 | TECH-08 | — | N/A | static | `grep -n "fromEnvironment" lib/main.dart` | manual | ⬜ pending |
| 02-03-04 | 03 | 2 | TECH-09 | — | N/A | unit | `flutter test test/favorites_race_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-03-05 | 03 | 2 | TECH-10 | — | N/A | static | `grep -n "autoStart" lib/screens/barcode_scanner.dart` | manual | ⬜ pending |
| 02-04-01 | 04 | 3 | UX-02 | — | N/A | widget | `flutter test test/rappel_details_widget_test.dart -x` | ❌ W0 | ⬜ pending |
| 02-04-02 | 04 | 3 | UX-04 | — | N/A | widget | `flutter test test/favorites_shimmer_test.dart -x` | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/rappel_model_test.dart` — stubs for TECH-01
- [ ] `test/image_utils_test.dart` — stubs for TECH-03
- [ ] `test/date_utils_test.dart` — stubs for TECH-04
- [ ] `test/rappel_provider_test.dart` — stubs for TECH-02 (RappelService provider)
- [ ] `test/favorites_provider_test.dart` — stubs for TECH-02 (FavoritesService provider)
- [ ] `test/rappel_service_gtin_test.dart` — stubs for TECH-06
- [ ] `test/contact_service_test.dart` — stubs for TECH-07
- [ ] `test/favorites_race_test.dart` — stubs for TECH-09
- [ ] `test/rappel_details_widget_test.dart` — stubs for UX-02
- [ ] `test/favorites_shimmer_test.dart` — stubs for UX-04

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Navigation tabs labels/icons updated | UX-03 | Visual inspection | Launch app, verify 4 tabs have clear labels and recognizable icons |
| Detail page enriched sections visible | UX-02 | Visual inspection | Open a real recall detail, verify lots/dates/actions sections present |
| Barcode scanner on real device | TECH-06 | Hardware required | Scan a real EAN-13 product; expect recall results or "aucun rappel" |
| Contact form sends real email | TECH-07 | External service | Submit form, check admin inbox for received message |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
