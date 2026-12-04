---
phase: 3
slug: alertes-personnalisees
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-06-20
---

# Phase 3 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | flutter_test (built-in) |
| **Config file** | none (uses default) |
| **Quick run command** | `flutter test test/subscription_service_test.dart test/mes_alertes_provider_test.dart -x` |
| **Full suite command** | `flutter test` |
| **Estimated runtime** | ~30 seconds |

---

## Sampling Rate

- **After every task commit:** Run `flutter test test/subscription_service_test.dart test/mes_alertes_provider_test.dart -x`
- **After every plan wave:** Run `flutter test`
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 30 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 03-01-01 | 01 | 0 | ALRT-01 | — | N/A | unit | `flutter test test/subscription_service_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-01-02 | 01 | 0 | ALRT-02 | — | N/A | unit | `flutter test test/subscription_service_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-01-03 | 01 | 1 | ALRT-01 | T-3-01 | Trim + max 100 chars on brand input before `addTagWithKey` | unit | `flutter test test/subscription_service_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-01-04 | 01 | 1 | ALRT-02 | — | N/A | unit | `flutter test test/subscription_service_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-02-01 | 02 | 1 | ALRT-05 | — | N/A | unit | `flutter test test/mes_alertes_provider_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-02-02 | 02 | 2 | ALRT-05 | — | N/A | widget | `flutter test test/mes_alertes_screen_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-03-01 | 03 | 1 | ALRT-03 | T-3-03 | Notification URL must link to official govt URL, not additionalData | unit | `flutter test test/notification_filter_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-04-01 | 04 | 2 | ALRT-04 | — | N/A | widget | `flutter test test/alertes_screen_test.dart -x` | ❌ W0 | ⬜ pending |
| 03-04-02 | 04 | 2 | UX-05 | — | N/A | widget | `flutter test test/cache_indicator_test.dart -x` | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/subscription_service_test.dart` — stubs for ALRT-01, ALRT-02 (service unit tests)
- [ ] `test/notification_filter_test.dart` — stubs for ALRT-03 (foreground filter logic, requires mock)
- [ ] `test/mes_alertes_provider_test.dart` — stubs for ALRT-05 (derived provider logic)
- [ ] `test/alertes_screen_test.dart` — stubs for ALRT-04 (CRUD widget tests)
- [ ] `test/mes_alertes_screen_test.dart` — stubs for ALRT-05 (feed screen widget tests)
- [ ] `test/cache_indicator_test.dart` — stubs for UX-05 (indicator visibility widget tests)
- [ ] `lib/models/subscriptions.dart` — value object needed before providers can be defined
- [ ] `lib/services/subscription_service.dart` — Wave 0 foundation (all service tests stub until this exists)
- [ ] `lib/providers/subscription_provider.dart` — must exist before Wave 0 provider tests import it
- [ ] `lib/providers/mes_alertes_provider.dart` — must exist before derived provider tests

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Push notification received on device when a new matching rappel arrives | ALRT-03 | Requires real OneSignal push from backend + live device | Subscribe to "Nestlé"; trigger test push via OneSignal dashboard with `brand: nestlé` in additionalData; confirm notification appears |
| "Follow brand" button visible on RappelDetailsPage | ALRT-01 | UI smoke test on real device | Open a rappel detail page; confirm "Suivre cette marque" button is present and tappable |
| Mes alertes tab visible in bottom navigation | ALRT-05 | Navigation change requires on-device verification | Open app; confirm 5th tab "Mes alertes" is visible; verify it shows filtered feed |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 30s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
