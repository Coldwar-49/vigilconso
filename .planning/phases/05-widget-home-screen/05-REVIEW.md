---
phase: 05-widget-home-screen
depth: standard
files_reviewed: 15
files_in_scope: 28
findings:
  critical: 1
  warning: 3
  info: 1
  total: 5
status: issues_found
---

# Phase 5 — Code Review

Couverture partielle : 15 fichiers sur 28 lus par le relecteur (non lus : tests, `sync_trigger_host.dart`, `widget_service.dart`, `widget_service_stub.dart`, `pubspec.yaml`, drawables, colors). CR-01 a été revérifié par l'orchestrateur (grep : `initializeDateFormatting` n'apparaît que dans `lib/main.dart:23`).

## Critical

### CR-01: widget jamais rafraîchi par la synchro de fond (locale fr_FR non initialisée dans l'isolate Workmanager)
**Fichiers :** `lib/services/widget_payload.dart:53`, `lib/utils/sync_date_format.dart:18`, `lib/services/background_sync_runner.dart:45-52`
`WidgetPayload.build` utilise `DateFormat('d MMM yyyy', 'fr_FR')`. Dans l'isolate de fond, `main()` ne s'exécute pas : `LocaleDataException`, avalée par les `catch`. Le widget garde alors des données anciennes ou vides. Les tests injectent un `widgetRefresher` factice et ne le détectent pas.
**Fix :** `await initializeDateFormatting('fr_FR');` avant le refresh dans `runBackgroundSync` (ou dans `callbackDispatcher`), plus un test de `WidgetPayload.build` sans initialisation préalable.

## Warnings

### WR-01: pas de rafraîchissement quand la synchro est ignorée (throttle)
`lib/providers/sync_provider.dart:189` — refresh seulement si `!result.skipped`. Un widget ajouté juste après une synchro reste vide jusqu'à la prochaine synchro réelle.

### WR-02: liens du widget perdus pendant l'onboarding
`lib/main.dart:141`, `lib/widgets/widget_link_host.dart:35,48` — avec `enabled == false` les liens sont ignorés ; `didUpdateWidget` n'est pas géré, donc le lien de lancement n'est pas rejoué.

### WR-03: `openWidgetLink` avale toutes les erreurs sans trace
`lib/services/widget_link_handler.dart:28` (et `widget_link_host.dart:46,53`) — ajouter `debugPrint` dans les `catch`.

## Info

### IN-01: code mort et constantes en dur
`widget_payload.dart:36-39` (variable `s` inutile), `RappelWidgetProvider.kt:73` (seuil 110 dp en dur), `LocalRappelStore.latest` décode tout le snapshot.

## Vérifié sans problème
`parseWidgetLink` strict (schéma, hôte, id numérique > 0) ; seule une fiche résolue en base locale est ouverte ; receiver limité à `APPWIDGET_UPDATE`, aucun intent-filter de schéma ; lecture défensive des prefs côté Kotlin.
