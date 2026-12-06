---
phase: 04-mode-offline
verified: 2026-12-06T00:00:00Z
status: human_needed
score: 4/4 critères ROADMAP vérifiés dans le code (comportement sur appareil réel non vérifié)
overrides_applied: 0
human_verification:
  - test: "Mise à jour par-dessus la baseline (04-16 Task 2, étape 1) : installer la baseline, ajouter favoris/marque/rappels lus, puis adb install -r du nouvel APK"
    expected: "Favoris, marque suivie et statut lu conservés ; détails complets du vieux favori après sync"
    why_human: "Aucun appareil Android disponible ; migration de données réelle"
  - test: "Mode avion + relance (listes, Fil, Recherche, photos, scanner)"
    expected: "Bandeau 'Hors ligne · données du <date>', données et photos visibles, scanner 'Vérification incomplète hors ligne'"
    why_human: "Comportement réseau réel / rendu visuel"
  - test: "Retour du réseau app ouverte et job de fond Workmanager (dumpsys jobscheduler / cmd jobscheduler run)"
    expected: "Sync auto en < ~10 s, aucune notification, date mise à jour"
    why_human: "Ordonnancement Android réel"
  - test: "Premier lancement hors ligne (pm clear sur appareil de test)"
    expected: "Vue 'Connectez-vous une première fois...' avec Réessayer"
    why_human: "Nécessite un appareil/émulateur"
  - test: "Web : servir build/web, DevTools Offline"
    expected: "sqlite3.wasm et drift_worker.js chargés, données et bandeau visibles hors ligne"
    why_human: "Navigateur réel (04-16 Task 2 jamais complétée, pas de SUMMARY de complétion du gate humain)"
---

# Phase 4 : Mode Offline - Rapport de vérification (rétroactive)

**Objectif :** L'app reste utilisable sans connexion, les rappels récents sont disponibles localement.
**Statut :** human_needed
**Re-vérification :** Non (vérification initiale rétroactive)

## Vérification des critères de succès ROADMAP

| # | Vérité | Statut | Preuve |
|---|--------|--------|--------|
| 1 | Mode avion : rappels de la session précédente accessibles | VERIFIE (code/tests) | `rappel_service.dart` : réseau puis repli `LocalRappelStore` (`fromLocal`) ; tests `offline_fallback_test`, `search_offline_test`, `home_offline_test`, `scanner_offline_test`. Test sur appareil : humain |
| 2 | Date de dernière sync visible sur l'accueil | VERIFIE | `SyncStatusBanner` utilisé dans `home_screen.dart:304` ; `SyncStatusBar` + `SyncDateFormat` ; tests `sync_status_bar_test`, `sync_date_format_test` |
| 3 | Sync auto au retour de la connexion | VERIFIE (code) | `sync_provider.dart:56` écoute `source.changes()` (connectivity_plus) ; `SyncTriggerHost` monté dans `main.dart:139` (reprise + sync) ; `sync_triggers_test`. Réel : humain |
| 4 | BDD locale = rappels des 30 jours après première sync | VERIFIE | `sync_service.dart` -> `replaceSnapshot` dans une transaction (`local_rappel_store.dart:190-218`) ; `sync_live_test` PASS (lignes locales == total_count, 04-16-GATE-RESULTS) |

**Score :** 4/4

## Artefacts

| Artefact | Statut | Détails |
|----------|--------|---------|
| `lib/data/app_database.dart` + `.g.dart` (committé) | OK | drift, tables recalls/recall_gtins/sync_state |
| `lib/data/local_rappel_store.dart` | OK | liste, recherche, GTIN, marques, snapshot |
| `lib/services/sync_service.dart` | OK | single-flight, purge, images |
| `lib/services/background_sync_mobile.dart` | OK | Workmanager périodique, contrainte réseau connecté |
| `lib/services/image_store_*.dart`, `widgets/offline_image.dart` | OK | stockage image local, no-op web |
| `web/sqlite3.wasm`, `web/drift_worker.js` | OK | présents, servis 200 (gate 04-16) |
| `pubspec.yaml` | OK | drift, drift_flutter, connectivity_plus, workmanager |

## Couverture des exigences

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| OFFL-01 | 04-07, 04-08, 04-09, 04-11, 04-12 | Consultation offline des rappels récents | SATISFAIT (auto) ; confirmation appareil en attente | Replis locaux dans `rappel_service.dart` ; tests offline_* / scanner_offline / home_offline ; suite complète 403 tests OK |
| OFFL-02 | 04-06, 04-10 | Sync en arrière-plan | SATISFAIT (auto) ; job réel en attente | `background_sync_mobile.dart` (registerPeriodicTask, NetworkType.connected), `sync_provider.dart` + `SyncTriggerHost` ; `background_sync_test`, `sync_triggers_test` |
| OFFL-03 | 04-04, 04-12 | Indicateur date de dernière sync | SATISFAIT | `sync_status_banner.dart`, `sync_status_bar.dart`, `sync_date_format.dart`, présent dans l'accueil |
| OFFL-04 | 04-02, 04-06 | BDD SQLite drift, 30 jours | SATISFAIT | `app_database.dart`, `replaceSnapshot` transactionnel, `sync_live_test` PASS |

Aucune exigence orpheline (OFFL-01..04 toutes déclarées).

## Vérifications comportementales

| Comportement | Commande | Résultat |
|--------------|----------|----------|
| Suite complète | `flutter test` | PASS : 403 réussis, 4 ignorés, 0 échec |
| Analyse, APK debug, build web, assets wasm | Gate 04-16 (automatisé) | PASS (rapporté dans 04-16-GATE-RESULTS.md, non rejoué) |

## Anti-patterns

Aucun bloquant relevé. Infos : 7 `withOpacity` dépréciés (gate 04-16).

## Points d'attention

- ROADMAP indique "8/16 plans executed" alors que 16 SUMMARY existent : incohérence de suivi, sans impact sur le code. 04-16-GATE-RESULTS indique la Task 2 humaine non terminée.
- iOS non vérifié.

## Vérification humaine requise

Voir frontmatter (5 éléments) : migration par-dessus baseline, mode avion, job de fond/retour réseau, premier lancement hors ligne, web hors ligne.

---
_Verified: 2026-12-06_
_Verifier: Claude (gsd-verifier)_
