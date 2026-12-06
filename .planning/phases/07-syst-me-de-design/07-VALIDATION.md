---
phase: 07
slug: syst-me-de-design
status: validated
nyquist_compliant: true
wave_0_complete: true
created: 2026-12-06
---

# Phase 07 — Validation Strategy

> Contrat de validation par phase pour l'échantillonnage de feedback pendant l'exécution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | flutter_test (SDK), 403 tests existants |
| **Config file** | none — défaut Flutter |
| **Quick run command** | `flutter test test/design` |
| **Full suite command** | `flutter test && flutter analyze` |
| **Estimated runtime** | ~120 seconds |

---

## Sampling Rate

- **After every task commit:** `flutter test test/design` + tests concernés
- **After every plan wave:** `flutter test && flutter analyze` (0 issue)
- **Before `/gsd-verify-work`:** suite complète verte
- **Max feedback latency:** 120 seconds

---

## Per-Task Verification Map

| Req | Behavior | Test Type | Automated Command | File Exists | Status |
|-----|----------|-----------|-------------------|-------------|--------|
| DSGN-01 | `AppTheme.light` primary bleu ; `RiskColors` distincts | unit | `flutter test test/design/app_theme_test.dart` | ✅ | ✅ green |
| DSGN-01 | `RiskLevel.fromText` couvre mots-clés + null/inconnu | unit | `flutter test test/design/risk_test.dart` | ✅ | ✅ green |
| DSGN-02 | `AppTheme.dark` + contraste >= 4.5 clair/sombre | unit | `flutter test test/design/contrast_test.dart` | ✅ | ✅ green |
| DSGN-03 | Police Inter, TextTheme ; aucun `fontSize:`/`Colors.red…` en dur dans screens/widgets | unit | `flutter test test/design/no_hardcoded_style_test.dart` | ✅ | ✅ green |
| DSGN-04 | `RiskBadge`, `AppCard`, `AppButton`, `AppChip`, `SectionHeader` sans overflow (textScale 1.3) | widget | `flutter test test/design/widgets_test.dart` | ✅ | ✅ green |
| DSGN-04 | `RappelCard` utilise les composants partagés ; tests existants verts | widget | `flutter test test/rappel_card_refresh_test.dart test/favorites_offline_test.dart` | ✅ | ✅ green |
| DSGN-03 | Police Inter embarquée, licence | unit | `flutter test test/design/font_assets_test.dart` | ✅ | ✅ green |
| DSGN-03/04 | Gardes style_scan par groupe | unit | `flutter test test/design` | ✅ | ✅ green |

Note : la garde globale `no_hardcoded_style_test.dart` a été placée en vague 4 (et non en vague 0) car elle ne peut être verte qu'après la migration de tous les écrans ; chaque plan de migration a sa propre garde par groupe.

Résultat final : `flutter analyze` 0 issue ; `flutter test` 533 tests passés, 4 ignorés, 0 échec.

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [x] `test/design/app_theme_test.dart`, `risk_test.dart`, `contrast_test.dart`, `no_hardcoded_style_test.dart`, `widgets_test.dart`
- [x] `test/helpers/` — helper `pumpThemed(tester, widget, brightness)`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Rendu clair/sombre cohérent | DSGN-01, DSGN-02 | Goût esthétique | `flutter run -d windows`, basculer clair/sombre, parcourir les écrans |

---

## Validation Sign-Off

- [x] All tasks have automated verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 120s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** automatique validée ; validation visuelle utilisateur en attente
