---
phase: 02-refactoring-qualite
verified: 2026-12-06T00:00:00Z
status: gaps_found
score: 3/4 critères ROADMAP vérifiés (SC2 partiel) ; 13/13 exigences implémentées, 2 partiellement (TECH-01, TECH-05)
re_verification: false
gaps:
  - truth: "Plus aucune utilisation de `dynamic` pour les données de rappel — tout est typé `Rappel` (SC2 / TECH-01)"
    status: partial
    reason: "Le modèle Rappel existe avec fromJson, mais plusieurs écrans manipulent encore des Map/dynamic"
    artifacts:
      - path: "lib/screens/rappel_details_page.dart"
        issue: "`final dynamic rappel;` + accès par clés (widget.rappel['...'])"
      - path: "lib/screens/home_screen.dart"
        issue: "List<dynamic> _latestRappels, _buildLatestRappelCard(dynamic rappel)"
      - path: "lib/screens/favorites_screen.dart"
        issue: "Map<String, dynamic> pour les favoris (FavoritesService stocke des maps)"
      - path: "lib/providers/favorites_provider.dart"
        issue: "toggle(Map<String, dynamic>)"
    missing:
      - "Typer RappelDetailsPage, HomeScreen et favoris avec Rappel (ou accepter explicitement l'écart via override)"
---

# Phase 2 : Refactoring & Qualité Technique, rapport de vérification

**Objectif :** Codebase propre : modèle typé, architecture Riverpod, zéro duplication, bugs critiques corrigés.
**Vérifié :** 2026-12-06 (rétroactif, état actuel du code)
**Statut :** gaps_found
**Re-vérification :** Non (vérification initiale rétroactive)

## Critères de succès ROADMAP

| # | Critère | Statut | Preuve |
|---|---------|--------|--------|
| 1 | `flutter analyze` = 0 issue | VERIFIED | `flutter analyze` : "No issues found!" |
| 2 | Plus de `dynamic` pour les données de rappel | FAILED (partiel) | Restes dans `rappel_details_page.dart:15`, `home_screen.dart:34,421`, `favorites_screen.dart`, `favorites_provider.dart:51`. `Rappel.raw` et `toJson()` servent de pont legacy (rappel.dart:26,78) |
| 3 | Scanner via API v2.1 | VERIFIED | `scan_lookup_service.dart` appelle `AppConstants.gtinApiBaseUrl` (…/api/explore/v2.1/…/rappelconso-v2-gtin-*) ; plus d'occurrence de `rappelconso0` dans lib/ |
| 4 | Formulaire de contact envoie réellement | VERIFIED (code) | `contact_screen.dart:~309-330` POST `$NEWSLETTER_API_URL/contact`, gestion statut/erreurs, plus de `Future.delayed`. Réception effective de l'email non vérifiable ici (backend) |

## Exigences

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| TECH-01 | 02-01 | Modèle `Rappel` typé + `fromJson`, `dynamic` remplacé | PARTIAL | `lib/models/rappel.dart` avec `Rappel.fromJson` ; mais `dynamic` persiste dans details/home/favoris (cf. gap) |
| TECH-02 | 02-02 | Migration Riverpod | SATISFIED | `ProviderScope` dans `main.dart:59` ; `providers/rappel_provider.dart` (AsyncNotifier `rappelServiceProvider`) ; écrans en `ConsumerWidget`/`ConsumerStatefulWidget` |
| TECH-03 | 02-01 | `_proxiedUrl` extrait vers `image_utils.dart` | SATISFIED | `utils/image_utils.dart` ; usages `ImageUtils.proxiedUrl` (home_screen:450, image_store_io:57) ; plus de `_proxiedUrl` privé |
| TECH-04 | 02-01 | `_parseDate` extrait vers `date_utils.dart` | SATISFIED (réserve) | `utils/date_utils.dart` existe mais n'est qu'un wrapper vers `RappelService.parseDate`, et n'est importé nulle part ; les appelants utilisent directement `RappelService.parseDate`. Plus de duplication, mais l'extraction est nominale. Le nom `DateUtils` entre en collision avec Flutter. Avertissement |
| TECH-05 | 02-02 | `RappelListScreen` délègue à `RappelService` | SATISFIED | `rappel_screen.dart` utilise `ref.watch/read(rappelServiceProvider)` ; aucun `http.` direct |
| TECH-06 | 02-03 | Scanner → API v2.1 | SATISFIED | cf. SC3 |
| TECH-07 | 02-03 | Contact → API réelle | SATISFIED | cf. SC4 |
| TECH-08 | 02-03 | OneSignal App ID via `--dart-define` | SATISFIED | `main.dart:16` `String.fromEnvironment('ONESIGNAL_APP_ID')` + garde si vide |
| TECH-09 | 02-03 | Race condition favoris | SATISFIED | `favorites_service.dart` : `Lock` (package synchronized) autour de toutes les écritures (l.36, 48, 54, 72) |
| TECH-10 | 02-03 | Cycle de vie caméra `IndexedStack` | SATISFIED | `barcode_scanner.dart` : `WidgetsBindingObserver`, drapeau `_scanning` (l.26) ; reprise `if (_scanning) _controller.start()` (l.55), `stop()` à la mise en pause (l.58) et à la fin du scan (l.124-125). Correctif récent confirmé. Voir note humaine ci-dessous |
| UX-02 | 02-04 | Détail enrichi (lots, dates clés, actions) | SATISFIED | `rappel_details_page.dart` : section dates clés (l.359-369), section « Lots concernés » (l.376), barre d'actions sticky (l.151), partage (l.132, 448) |
| UX-03 | 02-02 | Navigation repensée | SATISFIED | `main_screen.dart` : `NavigationBar` Material 3 + `IndexedStack`, badge d'alertes. Cohérence perçue : jugement humain |
| UX-04 | 02-04 | Shimmer homogène | SATISFIED (réserve) | `widgets/shimmer_loading.dart` utilisé dans alertes, favoris, home, mes_alertes, rappel, search. `CircularProgressIndicator` restants uniquement dans le scanner, le bouton contact et un bouton de home (indicateurs de bouton, acceptable) |

Exigences orphelines : aucune (TECH-11..13 relèvent de la phase 6).

## Anti-patterns

| Fichier | Pattern | Sévérité |
|---------|---------|----------|
| `rappel_details_page.dart:74` | Commentaire « Dynamic map access » : dette assumée | Warning |
| `utils/date_utils.dart` | Wrapper mort, non importé ; collision de nom avec Flutter `DateUtils` | Warning |
| `ROADMAP.md` / `REQUIREMENTS.md` | Cases Phase 2 toujours non cochées / « Pending » alors que le code est livré | Info (à mettre à jour) |

## Vérification humaine recommandée

1. **Caméra** : sur appareil, ouvrir l'onglet Scanner, passer sur un autre onglet puis mettre l'app en arrière-plan et la reprendre. La caméra ne doit pas se rallumer hors scan actif.
2. **Contact** : envoyer un message avec `NEWSLETTER_API_URL` pointant vers le backend et vérifier la réception de l'email.
3. **Scanner** : scanner un EAN connu et vérifier que le résultat s'affiche.
4. **UX-03** : jugement de cohérence de navigation.

## Synthèse

Le code de la phase est largement livré et 12 exigences sur 13 sont satisfaites (analyse propre, Riverpod, scanner v2.1, contact, OneSignal, verrou favoris, cycle de vie caméra, détail enrichi, shimmer). Le seul écart bloquant est le critère SC2 / TECH-01 : `dynamic` subsiste pour les données de rappel dans la page de détail, l'accueil et les favoris. Deux options : typer ces écrans avec `Rappel`, ou accepter l'écart via un `overrides:` (le stockage legacy des favoris et du cache est en `Map`). Les points humains ci-dessus restent à valider ; si l'écart est accepté, le statut passerait à `human_needed`.

_Vérifié : 2026-12-06_
_Vérificateur : Claude (gsd-verifier)_
