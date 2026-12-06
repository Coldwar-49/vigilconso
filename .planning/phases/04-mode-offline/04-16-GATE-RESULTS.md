# 04-16 Gate results (Task 1 automatisee, partiel)

Date: 2026-12-06. Branche wip/phase-4-mode-offline. Plan 04-16 NON termine: Task 2 (verification humaine sur appareil et navigateur) reste a faire. Pas de SUMMARY de completion.

| # | Controle | Commande | Resultat |
|---|----------|----------|----------|
| 1 | Analyse statique | `flutter analyze` | PASS: 0 erreur, 0 warning, 8 infos (7 `withOpacity` deprecies dans about/categories/home/onboarding, 1 `use_super_parameters` dans widget_test.dart) |
| 2a | Suite sans widget_test | `flutter test $(find test -name '*_test.dart' ! -name widget_test.dart)` | PASS: 336 passes, 4 ignores, 0 echec |
| 2b | Suite complete | `flutter test` | PASS conforme: 336 passes, 4 ignores, 1 echec = `test/widget_test.dart` "Counter increments smoke test" (echec connu, TECH-13 phase 6) |
| 3 | Comptage live | `LIVE_API=1 flutter test test/sync_live_test.dart` | PASS (reseau disponible): lignes locales == total_count |
| 4 | APK debug | `flutter build apk --debug` | PASS: `build/app/outputs/flutter-apk/app-debug.apk` produit (44 s, pas de manque de memoire) |
| 5 | Web release | `flutter build web --release --base-href /vigilconso/` | PASS: `build/web/sqlite3.wasm` (758836 o) et `drift_worker.js` (363283 o) presents. Note: sous Git Bash il faut `MSYS_NO_PATHCONV=1` sinon le base-href est reecrit en `C:/Program Files/Git/...` |
| 6 | Service local | `python -m http.server 8765 --directory build/web` + curl -I | PASS: sqlite3.wasm 200 `application/wasm`; drift_worker.js 200. Serveur arrete, aucun processus python restant |
| 6b | `Image.network` global | grep dans lib hors commentaires et hors local_image_web.dart / offline_image.dart | PASS: aucun resultat |
| 6c | Baseline upgrade | BASELINE.txt + apksigner | PASS (preparation): baseline `C:/Users/fabri/vigilconso-baseline/app-baseline-debug.apk` (source 3, reconstruite du commit 6036933, pas une app copiee d'un appareil). Certificat baseline SHA-256 `f641fa87a06b7e0060d782a591ce2e4da0e13989d1bc8e6f166b2a2030c4e662` == certificat du nouvel app-debug.apk (identique). Etape 1 de Task 2 peut etre lancee |
| 7 | Hygiene git | `git ls-files ...`, `git check-ignore` | PASS: app_database.g.dart, web/sqlite3.wasm, web/drift_worker.js suivis; `android/java_pid12160.hprof` ignore; rien de stage; `.claude/settings.local.json` modifie mais non stage |
| 8 | VALIDATION.md | mise a jour manuelle | Fait (voir 04-VALIDATION.md) |

Deviations: aucune correction de code necessaire.

## Restant pour l'humain (Task 2, appareil Android / navigateur)

Aucun appareil Android detecte; iOS non verifiable (non verifie).

1. Mise a jour par-dessus la baseline (OBLIGATOIRE): installer la baseline, ajouter 2 favoris (dont un ouvert depuis la liste), suivre une marque, ouvrir 2 rappels, puis `adb install -r build/app/outputs/flutter-apk/app-debug.apk`. Favoris, marque, statut lu conserves; apres sync, l'ancien favori affiche ses details complets. Ne JAMAIS desinstaller en cas de INSTALL_FAILED_UPDATE_INCOMPATIBLE.
2. Lancement en ligne: "Mis a jour a l'instant" sur l'accueil; ajouter un favori de plus.
3. Mode avion + relance: bandeau "Hors ligne · donnees du <date>", listes/Fil/Recherche (mention 30 jours, message neutre sans "Aucun rappel ne correspond"), photos, photos du favori, boutons Fiche officielle/PDF desactives.
4. Scanner hors ligne: produit absent = "Verification incomplete hors ligne"; produit recemment rappele = rappele.
5. Reseau retabli app ouverte (<5 min apres derniere sync): "Synchronisation..." sous ~10 s, bandeau disparait; avec Wi-Fi sans internet, pull-to-refresh: message d'echec avec "Reessayer".
6. Pull to refresh sur l'accueil.
7. Job de fond: `adb shell dumpsys jobscheduler | grep -i vigilconso`, forcer via `adb shell cmd jobscheduler run -f com.example.vigilconso <jobId>`, aucune notification, date mise a jour apres relance.
8. Premier lancement hors ligne: `adb shell pm clear` UNIQUEMENT sur emulateur/appareil de test, sinon BLOCKED.
9. Navigateur: servir build/web (python http.server 8765), pas de 404 pour sqlite3.wasm/drift_worker.js, date affichee, DevTools Offline: donnees visibles avec bandeau (si 404 d'assets, rebuild avec `--base-href /`).
