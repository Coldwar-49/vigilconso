---
phase: 05-widget-home-screen
plan: 02
subsystem: widget
tags: [android, kotlin, home_widget, appwidget, remoteviews]
requires: [05-01]
provides:
  - RappelWidgetProvider (HomeWidgetProvider rendant les prefs en RemoteViews)
  - Ressources widget (layout, couleurs clair/sombre, chaines, drawables, appwidget-provider)
  - Declaration du receiver au manifeste
affects: [05-03, 05-04]
tech-stack:
  added: []
  patterns: [lecture defensive des prefs, Intent explicite via HomeWidgetLaunchIntent]
key-files:
  created:
    - android/app/src/main/kotlin/com/example/vigilconso/RappelWidgetProvider.kt
    - android/app/src/main/res/layout/rappel_widget.xml
    - android/app/src/main/res/xml/rappel_widget_info.xml
    - android/app/src/main/res/drawable/widget_background.xml
    - android/app/src/main/res/drawable/ic_widget_alert.xml
    - android/app/src/main/res/values/colors.xml
    - android/app/src/main/res/values-night/colors.xml
    - android/app/src/main/res/values/strings.xml
  modified:
    - android/app/src/main/AndroidManifest.xml
decisions:
  - "Aucun intent-filter de schema vigilconso ; flutter_deeplinking_enabled=false (T-5-05)"
metrics:
  tasks: 2
  completed: 2026-12-06
---

# Phase 5 Plan 02: Partie native Android du widget Summary

Provider Kotlin defensif, layout carte clair/sombre et manifeste : le widget « VigilConso — Dernier rappel » est declare, compile et ouvre `vigilconso://rappel?id=N` (ou `vigilconso://home` a l'etat vide).

## Commits
- 13f2a27 : ressources (couleurs, chaines, drawables, layout, appwidget-provider 3600000 ms, 3x1 redimensionnable)
- 628e2ce : RappelWidgetProvider.kt et receiver au manifeste

## Verification
- `flutter build apk --debug` : app-debug.apk produit.
- Greps d'acceptation : `scheme` = 0 occurrence dans le manifeste, meta-data appwidget et flutter_deeplinking_enabled presents, aucune couleur en dur dans le layout.
- Signatures `HomeWidgetProvider`, `HomeWidgetLaunchIntent.getActivity(context, Class, Uri?)` et `HomeWidgetPlugin.getData` confirmees dans home_widget-0.10.0.
- Rendu et clic sur appareil : UAT (plan 04).

## Deviations from Plan
Aucune. Note : la surcharge `onAppWidgetOptionsChanged` relit les prefs via `HomeWidgetPlugin.getData(context)`.

## Known Stubs
Aucun (les textes d'exemple du layout ne servent qu'a l'apercu et sont ecrases a chaque onUpdate).

## Threat Flags
Aucun. T-5-05 et T-5-06 mitiges (Intent explicite, pas de filtre de schema, rid filtre par chiffres, valeurs vides -> etat vide).

## Self-Check: PASSED
