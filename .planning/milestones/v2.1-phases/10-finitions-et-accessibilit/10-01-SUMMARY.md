---
phase: 10-finitions-et-accessibilit
plan: 01
subsystem: ui
tags: [flutter, localisation, libelles, version]

requires:
  - phase: 09.1-correctifs-bloquants-avant-finitions
    provides: fiche détail avec lots, liens et préconisations sanitaires
provides:
  - AppConstants.appVersion comparée à pubspec.yaml par un test
  - categoryLabel et formatDisplayDate (lib/utils/display_labels.dart)
  - textes Material en français (flutter_localizations, locale fr_FR)
affects: [10-02, 10-03, 10-04, 10-05]

tech-stack:
  added: [flutter_localizations (SDK Flutter)]
  patterns: [valeurs de l'API mises en forme à l'affichage seulement, repli sur la valeur brute]

key-files:
  created:
    - lib/utils/display_labels.dart
    - test/app_version_test.dart
    - test/display_labels_test.dart
    - test/app_localizations_test.dart
  modified:
    - pubspec.yaml
    - pubspec.lock
    - lib/main.dart
    - lib/utils/constants.dart
    - lib/screens/about_screen.dart
    - lib/screens/rappel_details_page.dart
    - lib/screens/contact_screen.dart
    - lib/screens/alertes_screen.dart
    - lib/widgets/scan_result_view.dart
    - lib/widgets/rappel_card.dart
    - lib/widgets/home/categories_row.dart
    - android/app/src/main/AndroidManifest.xml
    - ios/Runner/Info.plist

key-decisions:
  - "POLISH-02 reste Pending jusqu'à la porte de fin de phase (10-05)"
  - "« ¤ » des préconisations sanitaires affiché en saut de ligne"

patterns-established:
  - "Catégories et dates affichées via display_labels.dart"

requirements-completed: []

duration: 17min
completed: 2026-12-08
---

# Phase 10 Plan 01 : libellés et informations exacts

**Version 2.1.0 et À propos exacts, dates en dd/MM/yyyy, catégories accentuées, accords corrigés et textes Material en français.**

## Performance

- **Durée :** environ 17 min
- **Terminé :** 2026-12-08
- **Tâches :** 3, plus un ajout demandé

## Réalisations

- `pubspec.yaml` en 2.1.0+3, À propos avec la description D-02 et l'e-mail seul, nom affiché « VigilConso » sur Android et iOS.
- « 1 autre rappel trouvé. » au singulier : le point ouvert de `09-refonte-des-crans/deferred-items.md` est corrigé.
- Même titre de catégorie depuis l'accueil et depuis la liste des catégories.
- Locale `fr_FR` et délégués Material français.
- Ajout hors plan : « ¤ » dans `preconisations_sanitaires` devient un saut de ligne, sans perte de texte.

## Commits

1. **Tâche 1 : version, À propos, nom affiché** : `c3da228`
2. **Tâche 2 : accords, ponctuation, dates, catégories** : `e83d41e`
3. **Tâche 3 : textes Material en français** : `a7b0578`
4. **Ajout : « ¤ » en saut de ligne** : `b3c8d7c`

Chaque test a été vu en échec avant le code. Les phases RED et GREEN partagent un commit (consigne : un commit par tâche).

## Vérification

- `flutter test` : 829 réussis, 4 ignorés.
- `flutter analyze` : aucun problème.
- Rien n'a été essayé sur un appareil ou un émulateur (noms natifs, sélecteur de période).

## Écarts par rapport au plan

- **[Règle 3] Tests existants** qui attendaient les anciens textes mis à jour : `scrn04_design`, `scanner_offline`, `home_blocks`, `rappel_card_layout`, `rappel_card_refresh`, `rappel_details_design`, `rappel_details_health_advice`.
- **Dépendances :** `intl` passe de 0.20.2 à 0.20.3 dans `pubspec.lock` ; la contrainte `^0.20.2` est inchangée.
- Le premier commit de la tâche 1 a été fait alors qu'un test échouait encore (code de sortie masqué par un tube) ; il a été corrigé aussitôt par amendement, avant tout push.

## Étape suivante

Prêt pour 10-02.

## Self-Check: PASSED

Les 4 fichiers créés existent et les 4 commits sont dans l'historique.
