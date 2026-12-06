---
phase: 05-widget-home-screen
verified: 2026-12-06T00:00:00Z
status: gaps_found
score: 3/4 must-haves verified
gaps:
  - truth: "Le widget se met à jour automatiquement (SC4)"
    status: failed
    reason: "CR-01 confirmé : la synchro de fond ne rafraîchit jamais le widget (LocaleDataException avalée)."
    artifacts:
      - path: "lib/services/widget_payload.dart"
        issue: "ligne 53 : DateFormat('d MMM yyyy','fr_FR') sans initializeDateFormatting dans l'isolate Workmanager"
      - path: "lib/services/background_sync_mobile.dart"
        issue: "callbackDispatcher n'initialise ni les données de locale ni ne les garantit avant runBackgroundSync()"
      - path: "lib/services/background_sync_runner.dart"
        issue: "l'exception du refresh est capturée (debugPrint) -> aucun signal d'échec"
    missing:
      - "await initializeDateFormatting('fr_FR') dans callbackDispatcher ou runBackgroundSync avant WidgetSync.refresh"
      - "Même correction pour SyncDateFormat.absolute (sync_date_format.dart:18)"
      - "Test de WidgetPayload.build sans initialisation préalable (les tests actuels font setUpAll(initializeDateFormatting))"
human_verification:
  - test: "Ajouter le widget depuis le sélecteur Android"
    expected: "Le widget 'Dernier rappel' apparaît et s'ajoute à l'écran d'accueil"
    why_human: "Pas d'appareil Android ; UAT différée par l'utilisateur"
  - test: "Affichage titre/catégorie/date puis appui sur le widget"
    expected: "Données du rappel le plus récent ; l'appui ouvre la page de détail de ce rappel"
    why_human: "Rendu RemoteViews et deep link non vérifiables sans appareil"
  - test: "Mise à jour automatique en arrière-plan (après correction CR-01)"
    expected: "Après un cycle Workmanager, le widget reflète le dernier rappel sans ouvrir l'app"
    why_human: "Comportement Workmanager/isolate réel"
---

# Phase 5 : Widget Home Screen - Rapport de vérification

**Objectif :** L'utilisateur voit le dernier rappel depuis son écran d'accueil Android sans ouvrir l'app.
**Statut :** gaps_found
**Re-vérification :** Non (vérification initiale)

## Vérité observables

| # | Vérité | Statut | Preuve |
|---|--------|--------|--------|
| 1 | Widget dans le sélecteur Android (WDGT-01) | VERIFIE (statique) | `RappelWidgetProvider` déclaré comme receiver dans AndroidManifest avec `APPWIDGET_UPDATE` et meta-data ; `res/xml/rappel_widget_info.xml` présent. Confirmation visuelle : humain. |
| 2 | Titre, catégorie et date du rappel le plus récent (WDGT-02) | VERIFIE (statique) | `WidgetPayload.build` lit `store.latest(limit:1)` (titre, catégorie, date) ; `RappelWidgetProvider.kt` lit les prefs et alimente RemoteViews avec état vide défensif. Rendu : humain. |
| 3 | Appui ouvre la page de détail (WDGT-03) | VERIFIE (statique) | Le provider utilise `HomeWidgetLaunchIntent` avec un URI contenant `rappel_id` ; `WidgetLinkHost` dans l'app gère le lien. Fonctionnement réel : humain. |
| 4 | Mise à jour automatique (SC4) | ECHEC (BLOCKER) | Voir ci-dessous. |

**Score :** 3/4

## Analyse CR-01 (vérifiée indépendamment)

- `initializeDateFormatting('fr_FR')` n'apparaît que dans `lib/main.dart:23` (grep sur `lib/`). Les isolates Dart ne partagent pas l'état ; l'isolate Workmanager (`callbackDispatcher`, `background_sync_mobile.dart:10`) n'exécute pas `main()`.
- `WidgetPayload.build` (`widget_payload.dart:53`) utilise `DateFormat(..., 'fr_FR')` : sans données de locale initialisées, intl lève `LocaleDataException`. Elle sort de `WidgetSync.refresh`, est capturée par `try/catch` dans `background_sync_runner.dart` (debugPrint) et `runBackgroundSync` retourne quand même `true`. Le widget n'est donc jamais mis à jour par la synchro de fond ; l'échec est silencieux.
- Le seul rafraîchissement fonctionnel passe par l'app au premier plan (`sync_provider.dart`, `main()` initialisé). Ce n'est pas "sans ouvrir l'app".
- `updatePeriodMillis="3600000"` ne fait que redéclencher `onUpdate` sur les prefs existantes ; il ne récupère aucune donnée. La fréquence Workmanager est de 6 h (pas 1 h) : l'écart avec "toutes les heures" du SC est à noter, mais le défaut bloquant est CR-01.
- Les tests injectent un `widgetRefresher` factice et `widget_payload_test.dart` initialise la locale en `setUpAll` : le défaut n'est pas détecté.

Conclusion : SC4 non atteint en conditions réelles. Gap bloquant.

## Couverture des exigences

| Exigence | Plans | Statut |
|----------|-------|--------|
| WDGT-01 | 05-01, 05-02, 05-03, 05-04 | Satisfaite (statique), UAT appareil en attente |
| WDGT-02 | 05-01, 05-02, 05-04 | Satisfaite (statique), UAT appareil en attente |
| WDGT-03 | 05-01, 05-02, 05-03, 05-04 | Satisfaite (statique), UAT appareil en attente |

Les 3 IDs sont présents dans REQUIREMENTS.md (lignes 44-46, tableau 115-117, encore marqués "Pending" : à cocher après clôture du gap). Aucune exigence orpheline. La mise à jour automatique (SC4) n'a pas d'ID WDGT dédié.

## Anti-patterns

| Fichier | Motif | Sévérité |
|---------|-------|----------|
| `background_sync_runner.dart:45-52` | Échec du refresh avalé, retour `true` | Bloquant (masque CR-01) |
| `background_sync_mobile.dart:14-16` | `catch (_) { return false; }` sans log | Warning |
| `sync_provider.dart:189` (WR-01) | Pas de refresh si synchro ignorée | Warning |
| `widget_link_host.dart` (WR-02) | Liens ignorés pendant l'onboarding | Warning |

## Connu / hors périmètre

- `test/widget_test.dart` (template Flutter) échoue depuis avant la phase : sans rapport avec cette phase.
- UAT appareil différée par l'utilisateur : points 1-3 listés en human_verification.

## Résumé des gaps

Un seul gap bloquant : le rafraîchissement automatique du widget est cassé dans l'isolate de fond (locale non initialisée). Correction minimale : appeler `initializeDateFormatting('fr_FR')` dans `callbackDispatcher`/`runBackgroundSync` avant le refresh, ajouter un test sans initialisation préalable, et décider si la fréquence de 6 h est acceptable face à "toutes les heures" (sinon, override explicite).

_Vérifié : 2026-12-06_
_Vérificateur : Claude (gsd-verifier)_
