# Phase 5: Widget Home Screen Android - Research

**Researched:** 2026-12-06
**Domain:** Widget Android (AppWidget XML/RemoteViews) piloté depuis Flutter via `home_widget`
**Confidence:** MEDIUM-HIGH (API `home_widget` lue directement dans le source du paquet 0.10.0 ; comportement sur appareil non vérifié)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- **D-01:** Mise à jour native Android toutes les heures (`updatePeriodMillis`/équivalent `home_widget`) : le widget relit la **base locale** (drift, phase 4), sans appel réseau propre. Pas de tâche dédiée.
- **D-02:** Le widget peut donc avoir jusqu'à 6 h de retard sur l'API (synchro de fond D-10 phase 4). Accepté ; la synchro doit aussi rafraîchir le widget à son issue.
- **D-03:** Hors ligne ou données anciennes : on garde le dernier rappel connu avec une ligne discrète « données du 4 déc. à 14:30 », cohérente avec D-13/D-14/D-16 de la phase 4.
- **D-04:** Un seul rappel : titre, catégorie, date. Pas de photo, pas de liste.
- **D-05:** Carte aux couleurs de l'app, thème clair/sombre automatique selon le système. Pas de Material You dynamique.
- **D-06:** Le rappel le plus récent, toutes catégories confondues (pas de filtre par abonnements).
- **D-07:** Base locale vide (jamais synchronisé, cf. D-08 phase 4) : message « Ouvrez VigilConso pour charger les rappels » ; un appui ouvre l'app sur l'accueil.
- **D-08:** Appui sur le widget : ouvre directement `RappelDetailsPage` du rappel affiché, app fermée ou ouverte. Retour arrière → accueil de l'app.
- **D-09:** Pas de bouton d'actualisation sur le widget (hors périmètre).

### Claude's Discretion
- Taille(s) et redimensionnement du widget, palette exacte, typographie, icône.
- Choix du mécanisme de deep link (intent/route) et du paquet `home_widget`.

### Deferred Ideas (OUT OF SCOPE)
- Photo du produit sur le widget, liste de plusieurs rappels, bouton d'actualisation, filtre par catégories suivies, Material You.
- Amélioration visuelle de l'écran d'accueil de l'app.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| WDGT-01 | Widget Android ajoutable, affiche le dernier rappel | `AppWidgetProvider` déclaré dans le manifeste + `appwidget-provider` XML ; données poussées par Dart via `HomeWidget.saveWidgetData` + `updateWidget` |
| WDGT-02 | Titre, catégorie, date de publication | Clés `libelle`/`libelle_produit`, `categorie_produit`, `date_publication` du JSON brut ; layout RemoteViews |
| WDGT-03 | Appui → page de détail | `HomeWidgetLaunchIntent.getActivity` avec URI `vigilconso://rappel?id=N` ; Dart : `initiallyLaunchedFromHomeWidget` + `widgetClicked` |
</phase_requirements>

## Summary

Stack retenue : `home_widget ^0.10.0` (publié sur pub.dev, SDK Dart >=3.10, minSdk 23) avec un widget **XML/RemoteViews** (provider Kotlin héritant de `HomeWidgetProvider`). Le paquet recommande désormais Jetpack Glance, mais pour une carte statique (3 textes) le XML est plus simple, sans Compose, et n'impose pas de dépendance Compose au build. [CITED: docs.page/abausg/home_widget/android-xml/overview] — `home_widget` embarque déjà `androidx.glance:glance-appwidget:1.2.0` en `api` (la classe `HomeWidgetLaunchIntent` en dépend), donc aucun ajout Gradle n'est nécessaire. [VERIFIED: source home_widget-0.10.0/android/build.gradle]

Constat clé qui nuance D-01 : `updatePeriodMillis` déclenche uniquement `onUpdate` **natif** (Kotlin) ; il ne lance pas Dart. Le widget ne peut donc relire que ce que Dart a déjà écrit dans les SharedPreferences du widget, sauf à lire SQLite en Kotlin (chemin de base drift, parsing JSON `raw` : fragile, à éviter). Recommandation : Dart écrit un instantané (id, titre, catégorie, date, horodatage de synchro) dans les prefs du widget **après chaque synchro réussie (premier plan et workmanager) et au lancement**, puis appelle `updateWidget`. L'`updatePeriodMillis` d'une heure (3 600 000 ms, au-dessus du plancher Android de 30 min) ne fait que re-rendre depuis les prefs. Comme le contenu de la base ne change qu'au moment d'une synchro, le résultat observable est identique à « relire la base toutes les heures » et respecte « pas de tâche dédiée ». À faire confirmer (A1).

**Primary recommendation :** `home_widget` + provider XML Kotlin ; Dart pousse un instantané après chaque synchro ; deep link par URI `vigilconso://rappel?id=<id>` dans l'Intent (`HomeWidgetLaunchIntent`) ; navigation via `navigatorKey` global ; `flutter_deeplinking_enabled=false` dans le manifeste.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Choix du rappel le plus récent + formatage | Dart (service) | Base drift | Réutilise `LocalRappelStore`, `RappelService.parseDate`, `SyncDateFormat` |
| Stockage de l'instantané widget | SharedPreferences natif (via `home_widget`) | — | Seul canal lisible par le provider Kotlin |
| Rendu du widget (layout, thème clair/sombre) | Android natif (RemoteViews XML) | — | Le widget ne tourne pas dans Flutter |
| Rafraîchissement horaire | Android (`updatePeriodMillis`) | Dart après sync | Re-rendu natif ; données renouvelées par la sync |
| Deep link vers la fiche | Android (PendingIntent) | Dart (navigatorKey) | L'intent porte l'URI ; Dart résout l'id dans la base locale |

## Standard Stack

### Core
| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| home_widget | ^0.10.0 (dernière sur pub.dev) [VERIFIED: pub.dev API] | Pont Flutter ↔ widget (données, update, clic) | Référence de l'écosystème ; fournit `HomeWidgetProvider`, `HomeWidgetLaunchIntent` |

Déjà présents et réutilisés : `workmanager ^0.10.10`, `drift`, `intl`, `shared_preferences`. Environnement : Flutter 3.47.6, AGP 8.12.1, Kotlin 2.2.20, Gradle 8.14.3, Java compile 17 (le `java -version` du shell affiche 1.8 mais le build projet cible 17 via Android Studio JDK ; non bloquant, build déjà fonctionnel en phase 4). [VERIFIED: pubspec.yaml, settings.gradle.kts, shell]

**Installation :** `flutter pub add home_widget`

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Widget XML | Jetpack Glance | Glance = Compose, plus lourd ; inutile pour 3 textes |
| Prefs poussées par Dart | Lecture SQLite en Kotlin | Duplique chemin DB + parsing JSON ; fragile |
| Tâche workmanager horaire | `updatePeriodMillis` | Écartée par D-01 |

## Architecture Patterns

### Flux
```
Sync réussie (SyncController premier plan | runBackgroundSync workmanager) ─┐
Lancement app (après 1er frame) ───────────────────────────────────────────┤
                                                                           v
                WidgetSyncService.refresh(store)   [Android seulement, sinon no-op]
                  store.latest(limit:1) + lastSuccessAt()
                  -> HomeWidget.saveWidgetData x N -> HomeWidget.updateWidget(qualifiedAndroidName)
                                                                           v
        SharedPreferences "HomeWidgetPreferences" <- onUpdate (Kotlin) <- updatePeriodMillis 1 h
                                                                           v
                RemoteViews (titre, catégorie, date, "données du …")
                  clic -> PendingIntent(MainActivity, data=vigilconso://rappel?id=N)
                                                                           v
   Dart : initiallyLaunchedFromHomeWidget (froid) / widgetClicked (chaud, singleTop)
          -> store.findById(N) -> navigatorKey.push(RappelDetailsPage)  (sous MainScreen)
```

### Structure recommandée
```
lib/services/widget_service.dart          # export conditionnel (stub / mobile) — convention existante
lib/services/widget_service_mobile.dart   # HomeWidget.* ; garde Platform.isAndroid
lib/services/widget_service_stub.dart     # no-op (web, desktop, tests)
lib/services/widget_payload.dart          # fonction pure rappel -> Map<String,String> (testable)
lib/services/widget_link.dart             # parse URI -> id ; ouverture via navigatorKey
android/app/src/main/kotlin/com/example/vigilconso/RappelWidgetProvider.kt
android/app/src/main/res/layout/rappel_widget.xml (+ layout-night non nécessaire si couleurs en values-night)
android/app/src/main/res/xml/rappel_widget_info.xml
android/app/src/main/res/values/colors.xml + values-night/colors.xml
```

### Pattern 1 : Provider XML
```kotlin
// Source : home_widget example (HomeWidgetExampleProvider.kt), adapté
class RappelWidgetProvider : HomeWidgetProvider() {
  override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray, prefs: SharedPreferences) {
    ids.forEach { id ->
      val v = RemoteViews(ctx.packageName, R.layout.rappel_widget)
      val rid = prefs.getString("rappel_id", null)
      val uri = if (rid != null) Uri.parse("vigilconso://rappel?id=$rid") else Uri.parse("vigilconso://home")
      v.setOnClickPendingIntent(R.id.widget_root,
        HomeWidgetLaunchIntent.getActivity(ctx, MainActivity::class.java, uri))
      // setTextViewText(...) ; état vide : message D-07, masquer catégorie/date
      mgr.updateAppWidget(id, v)
    }
  }
}
```
Manifeste (dans `<application>`) : `<receiver android:name=".RappelWidgetProvider" android:exported="true">` avec `<intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter>` et `<meta-data android:name="android.appwidget.provider" android:resource="@xml/rappel_widget_info"/>`. [VERIFIED: example AndroidManifest]

`rappel_widget_info.xml` : `updatePeriodMillis="3600000"`, `initialLayout="@layout/rappel_widget"`, `resizeMode="horizontal|vertical"`, `widgetCategory="home_screen"`, `minWidth/minHeight` ~ 180dp x 80dp, `targetCellWidth="3" targetCellHeight="1"` (API 31+, ignoré avant), `description` et `previewLayout` (API 31+) optionnels. Une seule taille redimensionnable suffit (discrétion).

### Pattern 2 : Données (Dart)
Clés : `rappel_id`, `titre`, `categorie`, `date_pub` (déjà formatée, `d MMM yyyy`, locale fr_FR), `synced_at` (texte « données du 4 déc. à 14:30 » via `SyncDateFormat.absolute`). Base vide : écrire `rappel_id=null` (supprimer les clés) -> état D-07. Titre : `libelle ?? libelle_produit ?? 'Produit sans nom'` (même logique que `rappel_card.dart`), catégorie `categorie_produit`.
Le texte « données du … » est figé à l'écriture : acceptable (date absolue, pas relative).

### Pattern 3 : Deep link côté Dart
- `GlobalKey<NavigatorState> navigatorKey` passé à `MaterialApp` (aucun aujourd'hui) ; Navigator.push depuis un contexte non-widget.
- Au démarrage : `HomeWidget.initiallyLaunchedFromHomeWidget()` après le premier frame (dans `SyncTriggerHost` ou un hôte dédié) ; en cours d'exécution : `HomeWidget.widgetClicked.listen`. Le paquet n'expose pas d'extra Intent : seule l'URI circule. [VERIFIED: source lib/src/home_widget.dart]
- URI `vigilconso://rappel?id=N` -> `LocalRappelStore.findById(int)` (à ajouter : `select(recalls)..where(id.equals(n))`, décoder `raw`) -> `RappelDetailsPage(rappel: map)`. `vigilconso://home` -> ne rien faire. Valider l'id (entier, schéma/hôte attendus), ignorer le reste (surface d'attaque : intent exporté).
- Si onboarding actif : ne pas pousser par-dessus l'onboarding ; attendre `MainScreen` (ou ignorer le lien tant que l'onboarding n'est pas terminé). Retour arrière -> `MainScreen` car `home:` reste la racine (D-08).

### Anti-Patterns
- Ouvrir `AppDatabase` dans le callback widget sans fermer : dans le runner workmanager, appeler le rafraîchissement **avant** `database.close()` ou réutiliser le `LocalRappelStore` du runner.
- Appeler `HomeWidget` sans garde plateforme : plante/échoue sur web/desktop/tests ; passer par le stub conditionnel et `try/catch` (ne jamais faire échouer une synchro à cause du widget).
- Mettre le widget dans le `SyncService` lui-même : le garder dans les appelants (provider sync + `runBackgroundSync`) pour ne pas casser les tests existants.

## Don't Hand-Roll

| Problème | Ne pas construire | Utiliser | Pourquoi |
|----------|-------------------|----------|----------|
| Pont données Flutter->widget | MethodChannel + prefs maison | `home_widget` | Gère prefs, update broadcast, intents |
| PendingIntent de lancement | Intent/flags manuels | `HomeWidgetLaunchIntent.getActivity` | Gère FLAG_IMMUTABLE et le démarrage depuis l'arrière-plan Android 14/15 |
| Formatage dates | Format maison | `SyncDateFormat.absolute`, `intl` | Cohérence avec la phase 4 |
| Tri "plus récent" | Nouveau tri | `LocalRappelStore.latest(limit:1)` | Déjà testé |

## Runtime State Inventory
Omise : phase greenfield (pas de renommage/migration).

## Common Pitfalls

### 1. Deep linking Flutter par défaut
**Quoi :** Depuis Flutter 3.27, `flutter_deeplinking_enabled` vaut true par défaut : une Intent avec `data` URI est transmise comme route initiale au Navigator, ce qui peut produire une route inconnue avec `home:`. [CITED: docs.flutter.dev/release/breaking-changes/deep-links-flag-change]
**Éviter :** ajouter dans `<activity>` : `<meta-data android:name="flutter_deeplinking_enabled" android:value="false"/>` et ne pas déclarer d'`intent-filter` pour le schéma (l'Intent est explicite, pas besoin de filtre). Vérifier sur appareil, démarrage à froid. (le comportement exact avec `home:` n'a pas été testé : MEDIUM)

### 2. `updatePeriodMillis` plancher et Doze
Android impose >= 30 min et ne réveille pas l'appareil en veille ; « toutes les heures » = au mieux. Valeur 3600000. Pas de précision exacte promise dans les critères.

### 3. Widget non rafraîchi après désinstallation de l'ordre des plugins / premier ajout
À l'ajout du widget avant toute synchro, les prefs sont vides : le layout doit gérer l'état vide (D-07) sans crash (`getString(..., null)`).

### 4. Thème sombre
Les RemoteViews suivent le thème système via `values-night/colors.xml` ; utiliser `@color/...` dans le layout, pas des couleurs en dur. Pas de `?attr` Material You (D-05). Rouge de marque `#CC1421` (`_brandRed` dans main.dart).

### 5. Cold start et timing
`initiallyLaunchedFromHomeWidget` doit être lu une seule fois après que le Navigator existe (post-frame) ; sinon le lien est perdu. En chaud (`singleTop` déjà configuré), `onNewIntent` alimente `widgetClicked`. S'abonner une seule fois (dispose).

### 6. Base ouverte par plusieurs isolates
Le runner workmanager ouvre sa propre `AppDatabase` ; lire `latest` et écrire les prefs dans le `try` avant `close()`. Un échec widget ne doit pas changer le retour booléen de la tâche.

### 7. `applicationId` / namespace `com.example.vigilconso`
Le provider doit vivre dans ce package ; `name=".RappelWidgetProvider"` dans le manifeste. Pour `updateWidget`, utiliser `qualifiedAndroidName: 'com.example.vigilconso.RappelWidgetProvider'` (ou `name:`).

### 8. Texte long
Titres longs : `maxLines=2` + `ellipsize=end` dans le layout.

## Code Examples

```dart
// Dart : écriture de l'instantané [VERIFIED: signatures dans home_widget-0.10.0 lib/src/home_widget.dart]
await HomeWidget.saveWidgetData<String>('titre', payload.titre);
await HomeWidget.updateWidget(qualifiedAndroidName: 'com.example.vigilconso.RappelWidgetProvider');
```
```dart
// Réception du clic
final initial = await HomeWidget.initiallyLaunchedFromHomeWidget();
HomeWidget.widgetClicked.listen(handleUri);
```
Remarque : confirmer les noms exacts des paramètres de `updateWidget` (`name`, `androidName`, `qualifiedAndroidName`) à la lecture de `lib/src/home_widget.dart` ligne ~60 lors de l'implémentation.

## State of the Art

| Ancien | Actuel | Impact |
|--------|--------|--------|
| Widget XML seulement | `home_widget` recommande Glance pour les nouveaux widgets | XML reste supporté ; choix justifié par la simplicité |
| Deep link Flutter désactivé par défaut | Activé par défaut depuis 3.27 | Désactiver explicitement (pitfall 1) |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | Réinterpréter D-01 : le re-rendu horaire natif relit les prefs écrites par Dart (pas SQLite directement) | Summary | Si l'utilisateur exige une lecture réelle de la base à chaque heure, il faudrait du Kotlin SQLite ou une tâche workmanager horaire (contredit « pas de tâche dédiée ») |
| A2 | `flutter_deeplinking_enabled=false` évite tout conflit de route avec `home:` | Pitfall 1 | Navigation initiale incorrecte au démarrage à froid ; à tester sur appareil |
| A3 | Android 14/15 autorise le démarrage d'activité depuis le PendingIntent du widget via `HomeWidgetLaunchIntent` | Pattern 1 | Clic sans effet ; vérifier sur appareil API 34+ |
| A4 | Noms de paramètres exacts de `updateWidget` | Code Examples | Erreur de compilation triviale |

## Open Questions (RESOLVED)

1. **D-01 vs réalité technique** (A1) : valider avec l'utilisateur ou accepter l'interprétation décrite ; faible risque car les données ne changent qu'à la synchro. RESOLVED: interprétation acceptée (D-02 tolère jusqu'à 6 h de retard ; le re-rendu horaire relit les prefs écrites après synchro).
2. **Appareil de test** : aucun émulateur/appareil vérifié dans cette recherche ; les vérifications de rendu/clic sont manuelles (comme les contrôles reportés de la phase 4). RESOLVED: contrôle reporté à l'UAT appareil du plan 05-04.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Flutter | build/tests | oui | 3.47.6 | — |
| Android SDK/Gradle | build natif | oui (projet buildé en phase 4) | AGP 8.12.1 / Gradle 8.14.3 | — |
| Appareil/émulateur Android | vérification widget | non vérifié | — | Contrôles manuels différés (UAT) |
| Accès réseau pub.dev | `pub add` | oui | home_widget 0.10.0 | — |

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | flutter_test (SDK) ; tests existants dans `test/` (drift en mémoire, fake_async) |
| Config file | aucun fichier dédié (analysis_options.yaml) |
| Quick run command | `flutter test test/widget_payload_test.dart test/widget_link_test.dart` |
| Full suite command | `flutter test` |

### Phase Requirements -> Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| WDGT-02 | Payload : titre (fallbacks libelle/libelle_produit), catégorie, date `d MMM yyyy`, « données du … » | unit | `flutter test test/widget_payload_test.dart` | Wave 0 |
| WDGT-01 / D-06 | Rappel le plus récent choisi sur toutes catégories ; base vide -> payload vide (D-07) | unit (drift mémoire) | `flutter test test/widget_payload_test.dart` | Wave 0 |
| WDGT-03 | Parsing URI `vigilconso://rappel?id=N` (valide, id non numérique, mauvais schéma) | unit | `flutter test test/widget_link_test.dart` | Wave 0 |
| WDGT-03 | `LocalRappelStore.findById` | unit | `flutter test test/local_rappel_store_test.dart` | existant, à étendre |
| WDGT-03 | Lien -> `RappelDetailsPage` poussée au-dessus de l'accueil, retour = accueil | widget test (navigatorKey, ProviderScope overrides) | `flutter test test/widget_link_test.dart` | Wave 0 |
| WDGT-01 | Refresh après sync : appelé en cas de succès, jamais bloquant en cas d'échec widget | unit (service widget injectable/fake) | `flutter test test/background_sync_test.dart test/sync_service_test.dart` | existants, à étendre |
| WDGT-01..03, critères 1 et 4 | Widget dans le sélecteur, rendu clair/sombre, clic à froid/chaud, MAJ horaire | manuel (appareil) | `flutter build apk --debug` (compilation) puis UAT | manuel |

### Sampling Rate
- **Par tâche :** tests ciblés ci-dessus + `flutter analyze`
- **Par vague :** `flutter test`
- **Gate phase :** suite complète verte + `flutter build apk --debug` OK avant `/gsd-verify-work` ; UAT appareil listé comme manuel/différé

### Wave 0 Gaps
- [ ] `test/widget_payload_test.dart`
- [ ] `test/widget_link_test.dart`
- [ ] Interface injectable du service widget (fake) pour tester les appelants sans plateforme
- Framework : aucune installation requise

## Security Domain

### Applicable ASVS Categories
| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2/V3 Auth/Session | non | — |
| V4 Access Control | oui (limité) | Provider `exported=true` requis par le système ; Intent de lancement explicite vers `MainActivity`, `FLAG_IMMUTABLE` (fourni par `HomeWidgetLaunchIntent`) |
| V5 Input Validation | oui | Parser l'URI du lien : schéma/hôte attendus, `id` entier ; résoudre dans la base locale, ne jamais naviguer vers une URL arbitraire |
| V6 Cryptography | non | — |

### Known Threat Patterns
| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Intent forgé par une autre app vers MainActivity avec URI piégée | Tampering | Validation stricte de l'URI ; aucun usage de l'URI comme URL ; pas d'`intent-filter` public pour le schéma |
| Données du widget visibles à l'écran verrouillé | Info disclosure | Données publiques (rappels officiels), risque accepté |
| Prefs widget corrompues | Tampering | Lecture défensive Kotlin (`getString(..., null)`) |

## Sources

### Primary (HIGH)
- Source du paquet `home_widget-0.10.0` (archive pub.dev) : `HomeWidgetProvider.kt`, `HomeWidgetIntent.kt`, `HomeWidgetExampleProvider.kt`, `AndroidManifest.xml` d'exemple, `build.gradle`, `lib/src/home_widget.dart`
- pub.dev/packages/home_widget (version 0.10.0)
- Codebase : `lib/main.dart`, `lib/data/local_rappel_store.dart`, `lib/services/background_sync_*.dart`, `lib/services/sync_service.dart`, manifeste, `settings.gradle.kts`

### Secondary (MEDIUM)
- docs.flutter.dev/release/breaking-changes/deep-links-flag-change (résultat de recherche)
- docs.page/abausg/home_widget (pages Glance et overview XML ; pages XML détaillées non accessibles)

### Tertiary (LOW)
- Comportement de la route initiale avec `home:` : non testé

## Metadata
**Confidence breakdown:**
- Standard stack : HIGH (source du paquet lue)
- Architecture : MEDIUM (A1 à confirmer ; pas de test appareil)
- Pitfalls : MEDIUM

**Research date:** 2026-12-06
**Valid until:** 2027-01-05
