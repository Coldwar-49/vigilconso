---
phase: 5
slug: widget-home-screen
status: approved
nyquist_compliant: true
wave_0_complete: true
created: 2026-12-06
---

# Phase 5 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | flutter_test (SDK) |
| **Config file** | none (analysis_options.yaml) |
| **Quick run command** | `flutter test test/widget_payload_test.dart test/widget_link_test.dart` |
| **Full suite command** | `flutter test` |
| **Estimated runtime** | ~3 min (suite complète) |

---

## Sampling Rate

- **After every task commit:** Run `flutter test test/widget_payload_test.dart test/widget_link_test.dart` + `flutter analyze`
- **After every plan wave:** Run `flutter test`
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 5 seconds (tests rapides)

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|-----------------|-----------|-------------------|-------------|--------|
| 5-01-01 | 01 | 1 | WDGT-01/02/03 | Lien `vigilconso://rappel?id=` validé (T-5-01) | unit | `flutter test test/widget_payload_test.dart test/widget_link_test.dart test/local_rappel_store_test.dart` | ✅ | ✅ green |
| 5-01-02 | 01 | 1 | WDGT-01/02/03 | N/A | analyse | `flutter analyze` | ✅ | ✅ green |
| 5-02-01 | 02 | 2 | WDGT-01/02/03 | N/A | build | `flutter build apk --debug` | ✅ | ✅ green |
| 5-02-02 | 02 | 2 | WDGT-01/02/03 | N/A | build | `flutter build apk --debug` | ✅ | ✅ green |
| 5-03-01 | 03 | 3 | WDGT-01/03 | N/A | unit | `flutter test test/widget_refresh_hooks_test.dart test/background_sync_test.dart` | ✅ | ✅ green |
| 5-03-02 | 03 | 3 | WDGT-01/03 | Intent forgé ignoré (T-5-11) | widget | `flutter test test/widget_link_host_test.dart` | ✅ | ✅ green |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

### Résultats du gate de phase (2026-12-06)

- `flutter analyze` : 0 erreur, 0 avertissement (8 infos préexistantes : `withOpacity`, super parameter).
- `flutter test` : 354 réussis, 4 ignorés, 1 échec = `test/widget_test.dart` (test compteur du template Flutter, préexistant et sans lien avec la phase).
- `flutter build apk --debug` : OK (`build/app/outputs/flutter-apk/app-debug.apk`).

---

## Wave 0 Requirements

Existing infrastructure covers all phase requirements.

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Présence dans le sélecteur de widgets et rendu 3x1 | WDGT-01 | Nécessite un lanceur Android réel | `flutter install`, ouvrir l'app, ajouter « VigilConso — Dernier rappel » : catégorie, titre, date, « données du … » |
| Thème clair/sombre conforme à 05-UI-SPEC | WDGT-02 | Rendu RemoteViews non testable en CI | Basculer le thème système : surface #FFF8F7/#201A1A, accent #CC1421/#FFB3AE |
| Clic à froid et à chaud ouvre la bonne fiche | WDGT-03 | Intent PendingIntent sur appareil | App fermée puis toucher le widget : fiche du bon rappel, retour -> accueil ; app en arrière-plan : une seule fiche |
| État vide et mise à jour horaire / redimensionnement | WDGT-01 | Dépend d'updatePeriodMillis et du lanceur | Effacer les données : « Ouvrez VigilConso pour charger les rappels » ; après >= 1 h contenu mis à jour ; 2 cellules de haut : titre 3 lignes max |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Feedback latency < 5s (tests rapides)
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** approved 2026-12-06 (UAT appareil différée)
