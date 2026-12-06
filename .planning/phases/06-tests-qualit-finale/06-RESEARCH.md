# Phase 6: Tests & Qualité Finale - Research

**Researched:** 2026-12-06
**Domain:** Tests Flutter (flutter_test, Riverpod 2.x, drift in-memory), qualité (flutter_lints), préparation release Android
**Confidence:** HIGH (audit fait par grep/exécution locale ; peu de dépendance externe)

## Summary

Il n'existe pas de CONTEXT.md : la roadmap fait foi. La phase est essentiellement un travail de **comblement de lacunes** et de nettoyage, pas de construction. La suite compte ~50 fichiers de test (362 tests verts), seul `test/widget_test.dart` (appli compteur factice) échoue. Les trois exigences sont déjà largement couvertes indirectement par des tests écrits pour les phases 3 à 5 (offline, sync, fil), mais ils sont dispersés dans des fichiers thématiques. Les manques réels sont : états **error** de `RappelListScreen` et `HomeScreen`, état **loading/error** de `RappelDetailsPage` (voir ci-dessous : peut être non applicable), tests unitaires de `FavoritesService` sur les cas simples (add/remove/doublons/JSON corrompu) et de `RappelService` pour le parsing HTTP (erreur 500, JSON invalide, `parseDate`).

`flutter analyze` rapporte 8 infos : 7 `withOpacity` déprécié (remplacer par `.withValues(alpha: x)`) et 1 `use_super_parameters` dans `widget_test.dart` (disparaît avec la suppression du fichier, TECH-13). Ce sont des corrections mécaniques sans risque.

Build release Android : **non prêt pour une soumission store**. `applicationId = "com.example.vigilconso"`, release signée avec la clé **debug**, aucun keystore ni `key.properties` configuré (`android/key.properties` est déjà dans `.gitignore`), licences SDK Android non acceptées (`flutter doctor`), JDK par défaut du PATH = 8 (Gradle/AGP requiert 17). Le plan 3 doit rapporter ça ; le changement d'applicationId et la création du keystore sont des décisions utilisateur.

**Primary recommendation:** Ne pas réécrire les tests existants. Supprimer `widget_test.dart`, ajouter 3 fichiers ciblés (`favorites_service_test.dart`, `rappel_service_http_test.dart`, 3 fichiers `*_states_test.dart` pour les écrans), corriger les 7 `withOpacity`, puis lancer `flutter test` + `flutter analyze`.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Parsing/sérialisation `Rappel` | Modèle (lib/models) | — | Pur Dart, test unitaire |
| Fetch API + cache + repli local | Service (lib/services/rappel_service.dart) | Store drift | Tests avec `http` MockClient + SharedPreferences mock |
| Favoris persistés | Service (SharedPreferences) | Provider Riverpod | Test unitaire avec `setMockInitialValues` |
| États loading/error/data des écrans | Écran + provider (AsyncNotifier) | — | Test widget avec override de provider |

## Standard Stack

Aucune nouvelle dépendance requise. [VERIFIED: pubspec.yaml]

| Library | Version | Purpose |
|---------|---------|---------|
| flutter_test (SDK) | Flutter 3.47.6 | testWidgets, matchers |
| flutter_riverpod | déjà présent | `ProviderScope(overrides:)`, `overrideWith(() => notifier)` |
| drift + drift/native | ^2.35.4 | `NativeDatabase.memory()` via `test/helpers/test_database.dart` |
| http (`http/testing.dart`, `http.runWithClient`) | présent | `MockClient` pour simuler réseau |
| shared_preferences | présent | `SharedPreferences.setMockInitialValues({})` |
| flutter_lints | ^5.0.0 | `analysis_options.yaml` inclut `flutter.yaml` |

Pas de mocktail/mockito : le projet utilise des **fakes écrits à la main** (sous-classes de notifier, `FakeConnectivity`, `FakeSyncController`). Rester dans cette convention. [VERIFIED: pubspec.yaml, test/helpers]

Note : le nom du package est `vigiconso` (imports `package:vigiconso/...`), alors que le dossier/projet s'appelle vigilconso et l'applicationId `com.example.vigilconso`. [VERIFIED: tests]

## Audit de couverture existante

### TECH-11 : unitaires

| Cible | Fichiers existants | Couvert | Manque réel |
|-------|-------------------|---------|-------------|
| Modèle `Rappel` | `rappel_model_test.dart` (10 tests) | fromJson champs requis, null, fallback libelle/modeles_ou_references, lien_vers_la_fiche_rappel, round-trip toJson, 17 clés, encodable | Quasi complet. Optionnel : types numériques inattendus (id String), dates invalides. **Aucun test obligatoire.** |
| `RappelService.fetchRappels` | `offline_fallback_test.dart` (16 appels), `rappel_list_freshness_test.dart` (URI demandée, tri), `search_offline_test.dart`, `scanner_offline_test.dart` | en ligne réseau d'abord, hors ligne local, cache SP frais (5 min), recherche, filtre date, store en échec, fallback ancien cache | **Réponse HTTP 500/404, JSON invalide, timeout** (chemin `catch` -> `_fallback`) à vérifier en test direct ; écriture du cache après succès (`_saveCache`) |
| `fetchSubscribedRappels`, `fetchLatestRappels`, `fetchSuggestions` | `offline_fallback_test.dart`, `phase3_gaps_test.dart` | hors ligne local, en ligne `onSource(false)`, erreur hors ligne sans local, aucun abonnement = pas de requête | Cas erreur HTTP en ligne |
| `RappelService.parseDate` | **aucun** test direct (`date_utils_test.dart` teste `DateUtils.parseDate`, une autre classe) | — | **Manque** : formats ISO, `dd/MM/yyyy`, vide, invalide (utilisée par le tri de `RappelListScreen`) |
| `AppConstants` (getCategoryFilter) | `services_test.dart` | complet | Rien. Note : le nom du fichier est trompeur (ne teste pas de service) |
| `FavoritesService` | `favorites_key_test.dart` (add/isFavorite/remove, clés legacy), `favorites_race_test.dart` (toggle concurrent/séquentiel), `favorites_enrichment_test.dart` (mergeEnriched), `favorites_offline_test.dart` (téléchargement images) | favoriteKey, add/remove/isFavorite, toggle concurrent, mergeEnriched, getFavorites vide | **Manque** : `addFavorite` doublon (pas de duplication), `removeFavorite` d'un id absent, `getFavorites` avec JSON corrompu dans SharedPreferences (si le code le gère : lire `favorites_service.dart` l.22-30 avant), persistance après relecture |
| `favoritesProvider` | `favorites_provider_test.dart` (2 tests : type seulement, quasi vide) | — | Test comportemental (build lit les favoris, toggle met à jour l'état) : optionnel mais utile |

### TECH-12 : widgets (loading / error / data)

Noms réels : `RappelListScreen` est dans `lib/screens/rappel_screen.dart`. [VERIFIED: grep]

| Écran | Loading | Error | Data | Fichiers |
|-------|---------|-------|------|----------|
| `HomeScreen` | `home_screen_loading_test.dart` (2 tailles, vérifie seulement l'absence d'exception, pas la présence des shimmers) | **Manque** : `_latestError = 'Impossible de charger les alertes.'` (home_screen.dart l.99) jamais asserté dans les tests (grep négatif) | `home_offline_test.dart` (DB d'abord, repli API, recharge après sync, compteur), `offline_first_launch_test.dart` | |
| `RappelListScreen` | Chemin `loading:` (6 `RappelCardShimmer`) **non asserté** ; `_SpyNotifier.refresh` passe par loading mais sans vérification | **Manque** : branche `error:` -> `_buildErrorState()` avec bouton "Réessayer" (rappel_screen.dart l.241, l.374). Les "Réessayer" des tests existants concernent la vue D-08 / sync bar, pas cette branche | `rappel_list_freshness_test.dart`, `list_fil_status_test.dart` (cartes, vide, hors ligne, 30 jours, refresh), `rappel_card_refresh_test.dart` | |
| `RappelDetailsPage` | Page prend un `Map rappel` synchrone en paramètre : **pas d'état loading ni error propre** (à confirmer en lisant le fichier ; grep `FutureBuilder/_loading/_error` = 0 résultat). Documenter comme "non applicable" avec un test sur données minimales/nulles | idem | `rappel_details_widget_test.dart` (Lots, Dates clés, Fiche officielle), `favorites_offline_test.dart` (coeur, boutons hors ligne/en ligne, OfflineImage), `phase3_gaps_test.dart` (suivre marque), `widget_link_host_test.dart` | Manque : rappel avec presque tous les champs null (robustesse) ; l'état "loading" éventuel = chargement des images / favori initial |

Recommandation : créer 3 fichiers dédiés, **nommés explicitement** pour que le vérificateur de phase les trouve :
- `test/home_screen_states_test.dart` : loading (shimmer `_AlertCardShimmer` présent, via `MockClient` avec Completer comme dans `home_screen_loading_test.dart`), error (MockClient renvoie 500 / lève, pas de DB -> texte "Impossible de charger les alertes."), data (MockClient `{"results":[{...}]}` ou DB seedée -> libellé visible).
- `test/rappel_list_screen_states_test.dart` : loading (notifier dont `build()` attend un `Completer` -> `find.byType(RappelCardShimmer)`), error (notifier `build()` lève `Exception` -> `find.text('Réessayer')` + tap relance `refresh`), data (liste de `Rappel` -> libellé visible).
- `test/rappel_details_page_states_test.dart` : data complet, données minimales (sans exception), état hors ligne déjà couvert -> référencer.

### TECH-13

`test/widget_test.dart` : supprimer (`git rm`). Ne pas le "remplacer" par un test factice ; la mention "remplacé par de vrais tests" de REQUIREMENTS est satisfaite par les 3 fichiers ci-dessus. Cela supprime aussi l'info `use_super_parameters`.

## Les 8 infos `flutter analyze` [VERIFIED: exécution locale]

| # | Fichier:ligne | Code actuel | Correction |
|---|---------------|-------------|------------|
| 1 | lib/screens/about_screen.dart:29 | `Theme.of(context).primaryColor.withOpacity(0.1)` | `.withValues(alpha: 0.1)` |
| 2 | lib/screens/categories_screen.dart:147 | `color.withOpacity(0.2)` | `color.withValues(alpha: 0.2)` |
| 3 | lib/screens/home_screen.dart:234 | `Colors.white.withOpacity(0.9)` | `Colors.white.withValues(alpha: 0.9)` |
| 4 | lib/screens/home_screen.dart:549 | `colorScheme.primary.withOpacity(0.1)` | `.withValues(alpha: 0.1)` |
| 5 | lib/screens/home_screen.dart:551 | `colorScheme.primary.withOpacity(0.2)` | `.withValues(alpha: 0.2)` |
| 6 | lib/screens/home_screen.dart:579 | `color.withOpacity(0.1)` | `color.withValues(alpha: 0.1)` |
| 7 | lib/screens/onboarding_screen.dart:124 | `page.color.withOpacity(0.12)` | `.withValues(alpha: 0.12)` |
| 8 | test/widget_test.dart:14 | `use_super_parameters` | Fichier supprimé (TECH-13) |

Aucun const impacté (si une expression était `const`, `withValues` n'est pas const : à surveiller à la compilation ; ici toutes les lignes sont non-const apparemment). `withValues` existe depuis Flutter 3.27, SDK actuel 3.47.6 OK. `android/**`, etc. sont exclus de l'analyse. Vérifier aussi que des tests golden/pixel ne dépendent pas de la couleur (aucun golden détecté).

## Préparation build release Android (rapport seulement) [VERIFIED: fichiers locaux]

| Point | État | Bloquant store ? |
|-------|------|------------------|
| `applicationId` / namespace | `com.example.vigilconso` (android/app/build.gradle.kts l.9, l.20) ; Play Store refuse le préfixe `com.example` | OUI (décision utilisateur ; renommer aussi `MainActivity` package/dossiers Kotlin, AndroidManifest, widget provider, google-services éventuel, canaux de notification) |
| Signature release | `signingConfig = signingConfigs.getByName("debug")` (TODO laissé) ; pas de `.jks`, pas de `android/key.properties` (déjà gitignoré) | OUI pour le store ; non bloquant pour `flutter build apk --release` (signé debug) |
| `android:label` | `"vigilconso"` (AndroidManifest l.4) : nom affiché à corriger ("VigilConso") | Qualité |
| Version | `1.1.0+2` (pubspec) | Non |
| Licences SDK | `flutter doctor` : "Some Android licenses not accepted" -> `flutter doctor --android-licenses` | Peut bloquer le build |
| JDK | PATH en premier : JDK 8 ; JDK 17 présents. Gradle exige JDK 17 (`JavaVersion.VERSION_17`) -> définir `JAVA_HOME` sur JDK 17 ou `flutter config --jdk-dir` | Peut bloquer le build |
| Appareil | Aucun appareil Android (adb absent du PATH) : UAT phase 5 non exécutée | Non pour le build |
| Artefacts parasites | `android/hs_err_pid*.log`, `java_pid12160.hprof`, `replay_pid*.log` : crashs JVM précédents (mémoire Gradle ?) ; vérifier `org.gradle.jvmargs` dans `android/gradle.properties` | Hygiène : ne pas committer |

Faisabilité : `flutter build apk --release` est probablement faisable après licences + JAVA_HOME JDK 17, mais les crashs JVM (hs_err) suggèrent un risque mémoire ; **non exécuté** dans cette recherche. Le plan 3 doit tenter le build (peut prendre plusieurs minutes, timeout long) et consigner le résultat ; si échec d'environnement, documenter plutôt que corriger l'infra. Les 5 tests UAT Android restent manuels (hors périmètre automatisable). [ASSUMED] : exigence R8/minify non vérifiée (aucun `minifyEnabled` dans le fichier = désactivé par défaut Flutter, OK).

Dépendance : le workflow `deploy.yml` ne fait que le build web, **aucune CI ne lance `flutter test`/`analyze`** (option : ajouter un workflow, hors périmètre sauf demande).

## Architecture Patterns

### Pattern 1 : écran avec notifier factice (déjà utilisé)
```dart
// Source: test/rappel_list_freshness_test.dart (convention du projet)
class _ErrorNotifier extends RappelNotifier {
  @override
  Future<List<Rappel>> build() async => throw Exception('boom');
}
class _LoadingNotifier extends RappelNotifier {
  final c = Completer<List<Rappel>>();
  @override
  Future<List<Rappel>> build() => c.future;   // ne jamais compléter -> loading
}
await tester.pumpWidget(ProviderScope(
  overrides: [
    ...offlineTestOverrides(),
    rappelServiceProvider.overrideWith(() => _ErrorNotifier()),
  ],
  child: const MaterialApp(home: RappelListScreen(categoryKey: 'all', categoryTitle: 'Tous')),
));
await tester.pump(); await tester.pump();   // PAS pumpAndSettle pour l'état loading (shimmer anime à l'infini)
expect(find.text('Réessayer'), findsOneWidget);
```
Attention : `RappelListScreen` appelle `_loadRappels` dans `initState` qui peut appeler `refresh` du vrai notifier ; dans les spies existants `refresh` est surchargé. Surcharger aussi `refresh` dans le notifier d'erreur sinon l'état d'erreur sera écrasé. [ASSUMED : à vérifier en lisant `_loadRappels`]

### Pattern 2 : service avec réseau simulé
```dart
// Source: test/rappel_list_freshness_test.dart
SharedPreferences.setMockInitialValues({});
await http.runWithClient(
  () => RappelService.fetchRappels(categoryKey: 'all'),
  () => MockClient((_) async => http.Response('boom', 500)),
);
```

### Pattern 3 : service SharedPreferences
`SharedPreferences.setMockInitialValues({})` dans `setUp` (voir favorites_race_test). Pour JSON corrompu : `setMockInitialValues({'favorites': ['pas du json']})` selon le format réel de `_key` (lire favorites_service.dart).

### Anti-patterns
- Ne pas créer de nouveau helper si `offlineTestOverrides()` suffit.
- Ne pas utiliser `pumpAndSettle` avec shimmer/animations infinies (timeout).
- Ne pas recopier les tests existants : étendre.

## Don't Hand-Roll

| Problème | Ne pas construire | Utiliser |
|----------|-------------------|----------|
| Réseau | faux serveur HTTP | `MockClient` + `http.runWithClient` |
| DB | mock drift | `newTestDatabase()` (NativeDatabase.memory) |
| Connectivité/sync | nouveaux fakes | `FakeConnectivity`, `FakeSyncController`, `offlineTestOverrides` |
| Prefs | wrapper | `SharedPreferences.setMockInitialValues` |
| Opacité | calcul manuel alpha | `Color.withValues(alpha:)` |

## Common Pitfalls

1. **Overrides Riverpod incomplets** : tout écran qui lit `localRappelStoreProvider`, `connectivitySourceProvider`, `imageStoreProvider`, `syncControllerProvider` doit passer par `...offlineTestOverrides()`, sinon ouverture d'une vraie DB/plugin natif (MissingPluginException). `Override` s'importe depuis `package:flutter_riverpod/misc.dart` (cf. helper).
2. **drift in-memory** : plusieurs DB par test -> warning, géré par `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true` dans le helper. `closeStreamsSynchronously: true` évite les timers résiduels ("A Timer is still pending"). Si un test crée sa propre `LocalRappelStore`, fermer la DB dans `addTearDown(db.close)`.
3. **Timers/animations** : shimmer et `PageView` auto-défilement de l'accueil (`_alertPageController`) laissent des timers ; finir les tests comme `home_screen_loading_test.dart` : `pumpWidget(const SizedBox())` puis `pump(Duration(seconds: 20))` pour purger les Timers avant la fin.
4. **État loading** : ne jamais compléter le `Completer` ni utiliser `pumpAndSettle`.
5. **`takeException`** : les erreurs de layout (overflow) apparaissent seulement via `tester.takeException()` ; vérifier à 2 tailles comme l'existant (800x600, 1280x720). Réinitialiser `tester.view` avec `addTearDown(tester.view.reset)`.
6. **Locale/intl** : `initializeDateFormatting('fr')` requis pour les écrans qui formatent des dates (cf. `list_fil_status_test`, `home_offline_test`).
7. **État statique** : `FavoritesService` utilise un `Lock` statique ; `SharedPreferences.setMockInitialValues` doit être appelé avant chaque test.
8. **Cache SP de `RappelService`** (clé `cached_rappels_v4_<cat>`, 5 min) : un test "erreur HTTP" doit partir de prefs vides, sinon le cache frais court-circuite le réseau (`fromCache: true`).
9. **Date dans les tests** : `fetchRappels` filtre sur `DateTime.now().year - 1` ; ne pas figer des dates qui deviendraient hors fenêtre.
10. **Suppression de widget_test.dart** : si `flutter test` est lancé avec un `--coverage` ou un chemin explicite, penser à ne plus le référencer.
11. **Windows / Git Bash** : `flutter test` complet ~ plusieurs minutes ; lancer en arrière-plan avec timeout élevé.

## Code Examples
Voir Patterns 1 à 3. `withValues` : `Colors.white.withValues(alpha: 0.9)`.

## Runtime State Inventory
Non applicable (pas de rename). Une seule note : le renommage éventuel de `applicationId` (hors périmètre sauf décision) affecterait le fournisseur de widget, les canaux de notification et les abonnements FCM existants.

## State of the Art

| Ancien | Actuel | Impact |
|--------|--------|--------|
| `Color.withOpacity(double)` | `Color.withValues(alpha:)` (Flutter >= 3.27) | 7 infos analyze |
| `Key? key` + `super(key: key)` | `super.key` | disparaît avec widget_test.dart |

## Assumptions Log

| # | Claim | Section | Risk |
|---|-------|---------|------|
| A1 | `RappelDetailsPage` n'a pas d'état loading/error propre | Audit TECH-12 | Si elle en a (ex. chargement favori), ajouter ces tests ; le planner doit relire le fichier |
| A2 | `RappelListScreen._loadRappels` peut écraser un état d'erreur du notifier factice | Pattern 1 | Test d'erreur faux-vert/rouge ; surcharger `refresh` |
| A3 | Pas de minify/R8 activé | Build | Aucun, informatif |
| A4 | Le build `flutter build apk --release` réussira après licences + JDK 17 | Build | Peut échouer (mémoire JVM) ; documenter plutôt que corriger |
| A5 | `getFavorites` gère (ou non) un JSON corrompu | Audit TECH-11 | Lire le code avant d'écrire le test ; si non géré, c'est un bug à signaler, pas à corriger ici |

## Open Questions (RESOLVED)

1. **Décision applicationId / keystore** : changer `com.example.vigilconso` et créer un keystore de release ? Le critère de succès de la phase ne l'exige pas ("prête pour soumission" est l'objectif général). Recommandation : consigner comme prérequis manuel de soumission, ne pas modifier sans accord utilisateur.
   RESOLVED : consigné comme prérequis manuel dans 06-RELEASE-READINESS.md (06-03, tâche 3), aucune modification d'`android/`.
2. **"Couverture des services principaux"** : pas de seuil chiffré ; recommandation : exécuter `flutter test --coverage` une fois et rapporter le % pour `rappel_service.dart` et `favorites_service.dart` (lcov), sans imposer de seuil.
   RESOLVED : mesuré sans seuil dans 06-03, tâche 2.

## Environment Availability

| Dépendance | Requis par | Dispo | Version | Repli |
|------------|-----------|-------|---------|-------|
| Flutter | tout | oui | 3.47.6 stable | — |
| Android SDK | build apk | oui (36.0.0) | licences non acceptées | `flutter doctor --android-licenses` (interactif) |
| JDK 17 | Gradle | présent mais pas en tête du PATH (JDK 8 d'abord) | 17.0.17 / 17.0.2 | `JAVA_HOME` |
| Appareil Android / adb | UAT phase 5 | non | — | tests manuels différés |
| Chrome | web | oui | — | — |

## Validation Architecture

### Test Framework
| Propriété | Valeur |
|-----------|--------|
| Framework | flutter_test (SDK 3.47.6) |
| Config | `analysis_options.yaml` (flutter_lints) ; pas de config test spéciale |
| Commande rapide | `flutter test test/<fichier>_test.dart` |
| Suite complète | `flutter test` (puis `flutter analyze`) |

### Requirements -> Tests

| Req | Comportement | Type | Commande | Fichier |
|-----|-------------|------|----------|---------|
| TECH-11 | Modèle Rappel | unit | `flutter test test/rappel_model_test.dart` | existe |
| TECH-11 | RappelService HTTP erreur, parseDate, cache | unit | `flutter test test/rappel_service_http_test.dart` | Wave 0 (à créer) |
| TECH-11 | FavoritesService doublon/absent/corrompu | unit | `flutter test test/favorites_service_test.dart` | Wave 0 (à créer) |
| TECH-12 | HomeScreen loading/error/data | widget | `flutter test test/home_screen_states_test.dart` | Wave 0 |
| TECH-12 | RappelListScreen loading/error/data | widget | `flutter test test/rappel_list_screen_states_test.dart` | Wave 0 |
| TECH-12 | RappelDetailsPage data/minimal | widget | `flutter test test/rappel_details_page_states_test.dart` | Wave 0 |
| TECH-13 | widget_test.dart supprimé | check | `test ! -f test/widget_test.dart` | — |
| Qualité | 0 issue | static | `flutter analyze` | — |

### Sampling
- Par tâche : le fichier de test concerné + `flutter analyze` sur le fichier modifié.
- Par vague : `flutter test`.
- Gate phase : `flutter test` 100% vert + `flutter analyze` "No issues found".

### Wave 0 Gaps
Les 5 fichiers de test ci-dessus ; aucun nouveau framework/helper nécessaire.

## Security Domain

Phase de tests/qualité : aucune nouvelle surface. ASVS V5/V6 non touchés. Points à signaler : signature release avec clé debug (V10/distribution) et `android/key.properties` doit rester gitignoré (déjà le cas) ; ne jamais committer de keystore. Ne pas committer `android/hs_err_pid*.log`, `*.hprof`, `replay_pid*.log` (vérifier `.gitignore`).

## Sources

### Primary (HIGH)
- Exécution locale `flutter analyze`, `flutter doctor`, lecture de `pubspec.yaml`, `android/app/build.gradle.kts`, `AndroidManifest.xml`, `.planning/ROADMAP.md`, `REQUIREMENTS.md`, `lib/**`, `test/**`.

### Secondary / Tertiary
- Aucune source web ; la compatibilité `withValues` (Flutter >= 3.27) vient de l'avis de dépréciation émis par l'analyseur lui-même. [VERIFIED: sortie analyze]

## Metadata

**Confidence:** audit de couverture HIGH pour les fichiers/tests listés (grep), MEDIUM pour les manques (certains tests existants non lus en détail : offline_fallback, list_fil_status, search_offline) ; le planner doit relire avant d'écrire pour éviter les doublons. Build Android : MEDIUM (non exécuté).
**Research date:** 2026-12-06 — **Valid until:** 30 jours
