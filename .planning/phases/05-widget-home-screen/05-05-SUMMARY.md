---
phase: 05-widget-home-screen
plan: 05
subsystem: widget / synchro de fond
tags: [gap-closure, CR-01, intl, workmanager]
requires: []
provides:
  - ensureFrDateFormatting() idempotent
  - refresh widget fonctionnel dans l'isolate Workmanager
affects: [WDGT-01, WDGT-02, WDGT-03]
key-files:
  created:
    - lib/utils/intl_init.dart
    - test/widget_payload_no_init_test.dart
  modified:
    - lib/utils/sync_date_format.dart
    - lib/services/widget_payload.dart
    - lib/services/background_sync_runner.dart
    - lib/services/background_sync_mobile.dart
    - test/background_sync_test.dart
    - .planning/ROADMAP.md
key-decisions:
  - "Échec du refresh widget en fond -> runBackgroundSync retourne false (Workmanager réessaie, données déjà en base) et l'erreur est journalisée"
metrics:
  completed: 2026-12-06
---

# Phase 5 Plan 05 : fermeture CR-01 Summary

Les données de locale fr_FR sont désormais chargées dans l'isolate Workmanager (helper `ensureFrDateFormatting`), si bien que `WidgetPayload.build` ne lève plus `LocaleDataException` ; l'échec du refresh n'est plus un succès silencieux.

## Réalisations
- `ensureFrDateFormatting()` appelé dans `WidgetPayload.build`, `SyncDateFormat.absolute`, `runBackgroundSync` et `executeTask`.
- `runBackgroundSync` retourne `false` si le refresh du widget échoue, avec `debugPrint` de l'exception et de la stack ; `callbackDispatcher` journalise au lieu de `catch (_)`.
- Nettoyage IN-01 (`_text`).
- Tests : `test/widget_payload_no_init_test.dart` (sans initialisation de locale) et test « refresher réel sans initialisation » dans `background_sync_test.dart`.

## RED consigné
Le fichier `widget_payload_no_init_test.dart` a d'abord été écrit seul : échec au chargement (le helper n'existait pas encore, erreur de compilation). Le défaut CR-01 lui-même (LocaleDataException sans initialisation) n'a pas été observé séparément avant le correctif ; les tests existants masquaient le défaut via `setUpAll(initializeDateFormatting)`.

## Deviations from Plan

**SC4 fréquence — override documenté.** Réaffichage natif horaire (`updatePeriodMillis=3600000`) depuis la base locale ; données rafraîchies par la synchro de fond Workmanager toutes les 6 h et à chaque synchro au premier plan. Retard API max ~6 h accepté (05-CONTEXT D-01/D-02). Consigné dans ROADMAP.md (critère 4). Si l'utilisateur veut une synchro réseau horaire, ouvrir une décision dédiée (coût batterie/réseau) ; hors périmètre de ce gap. Fréquence Workmanager inchangée (`Duration(hours: 6)`).

Sinon : plan exécuté comme écrit. Deux erreurs de saisie (échappement `\n` dans un script) corrigées avant commit.

## Vérification
- `flutter test` : 358 verts ; seul `test/widget_test.dart` (template Flutter, préexistant, connu) échoue.
- `flutter analyze` sur les fichiers touchés : aucun problème ; les infos restantes du dépôt sont préexistantes.
- UAT appareil toujours différée.

## Commits
- 2c67d19 : fix(05-05) initialisation fr_FR + test sans init
- 38bec9e : fix(05-05) isolate de fond + échec du refresh observable
- ROADMAP + SUMMARY : commit docs(05-05)

Note : `.planning/STATE.md` non modifié (il contient des changements non commités sans rapport, laissés intacts).

## Self-Check: PASSED
