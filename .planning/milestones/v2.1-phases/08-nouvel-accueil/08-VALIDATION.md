---
phase: 8
slug: nouvel-accueil
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-12-07
---

# Phase 8 — Validation Strategy

> Contrat de validation de la phase pendant l'exécution. Source : section « Validation Architecture » de `08-RESEARCH.md`.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | `flutter_test` (SDK), `http/testing`, drift en mémoire |
| **Config file** | aucun ; helpers dans `test/helpers/` |
| **Quick run command** | `flutter test test/home_offline_test.dart test/home_screen_states_test.dart test/home_screen_loading_test.dart test/design` |
| **Full suite command** | `flutter test && flutter analyze` |
| **Estimated runtime** | ~90 secondes |

Point de départ mesuré : 533 tests réussis, 4 ignorés, `flutter analyze` à 0 issue.

---

## Sampling Rate

- **After every task commit:** test ciblé + `flutter analyze`
- **After every plan wave:** `flutter test`
- **Before `/gsd-verify-work`:** suite complète verte et analyse à 0 issue
- **Max feedback latency:** 120 secondes

---

## Requirement Verification Map

| Requirement | Test Type | Automated Command | File Exists | Status |
|-------------|-----------|-------------------|-------------|--------|
| HOME-01 | widget | `flutter test test/home_header_test.dart` | ❌ W0 | ⬜ pending |
| HOME-02 | widget | `flutter test test/home_screen_states_test.dart test/home_offline_test.dart` | ✅ à adapter | ⬜ pending |
| HOME-03 | widget | `flutter test test/home_header_test.dart` | ❌ W0 | ⬜ pending |
| HOME-04 (données) | unit | `flutter test test/follow_summary_provider_test.dart` | ❌ W0 | ⬜ pending |
| HOME-04 (affichage) | widget | `flutter test test/home_follow_summary_test.dart` | ❌ W0 | ⬜ pending |
| HOME-04 (navigation) | widget | `flutter test test/home_navigation_test.dart` | ❌ W0 | ⬜ pending |
| D-07 (notifications) | widget | `flutter test test/notifications_toggle_test.dart` | ❌ W0 | ⬜ pending |
| Contrat UI (320 px, 200 %, sombre) | widget | `flutter test test/home_screen_loading_test.dart` | ✅ à étendre | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/home_header_test.dart`
- [ ] `test/follow_summary_provider_test.dart`
- [ ] `test/home_follow_summary_test.dart`
- [ ] `test/home_navigation_test.dart`
- [ ] `test/notifications_toggle_test.dart`
- [ ] `test/helpers/` : faux provider de notifications et amorçage des abonnements

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Permission et désactivation des notifications | D-07 | Dépend du système | Sur appareil, activer puis désactiver depuis l'accueil et l'onglet Alertes |
| Icônes de la barre d'état en clair et sombre | Contrat UI | Rendu système | Basculer le thème de l'appareil et observer l'accueil |
| Fluidité du repli de l'en-tête | HOME-01 | Perception | Faire défiler l'accueil sur appareil |
| Comportement du clavier | HOME-01 | Dépend du système | Saisir une recherche et valider au clavier |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 120s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
