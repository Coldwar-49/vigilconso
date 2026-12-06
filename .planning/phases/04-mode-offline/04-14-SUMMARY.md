---
phase: 04-mode-offline
plan: 14
subsystem: favorites-details
tags: [offline, favorites, images, riverpod]
requires: [04-03, 04-05, 04-09, 04-13]
provides:
  - Téléchargement immédiat des photos à l'ajout en favori (D-19)
  - Page de détails, favoris et cartes via OfflineImage
key-files:
  created: [test/favorites_offline_test.dart]
  modified: [lib/providers/favorites_provider.dart, lib/screens/rappel_details_page.dart, lib/screens/favorites_screen.dart, lib/widgets/rappel_card.dart, test/helpers/offline_overrides.dart, test/phase3_gaps_test.dart, test/rappel_details_widget_test.dart]
requirements: [OFFL-01]
metrics:
  completed: 2026-12-06
---

# Phase 4 Plan 14: Favoris et détails hors ligne Summary

Ajouter un favori épingle aussitôt toutes ses photos (même en données mobiles), et favoris, détails et cartes affichent les images du store local ; hors ligne, les liens officiels sont désactivés avec explication.

## Réalisé
- `FavoritesNotifier.toggle` renvoie `bool` ; si le rappel devient favori, `ImageStore.downloadAll(ImageUtils.extractImageUrls(...))` est lancé sans attente, hors du verrou FavoritesService, erreurs ignorées (T-04-43).
- Page de détails : cœur via `favoritesProvider.notifier.toggle`, `OfflineImage` (galerie et plein écran), parseur `ImageUtils`, barre d'actions : Fiche officielle et PDF désactivés hors ligne + légende « Liens disponibles avec une connexion » (T-04-44). `_followBrand` inchangé.
- `favorites_screen.dart` et `rappel_card.dart` : `ImageUtils.firstImageUrl` + `OfflineImage`, plus aucun `Image.network`.
- `offlineTestOverrides` accepte désormais `imageStore:` ; tests existants (details, phase3_gaps) passés sur `offlineTestOverrides()`.
- 9 tests dans `test/favorites_offline_test.dart` (D-19 ajout/retrait/échec, détails hors ligne et en ligne, cartes, favoris).

## Commits
- 970e2d0 : tâche 1 (provider, détails, tests)
- d757605 : tâche 2 (favoris, carte)

## Deviations from Plan
**1. [Rule 3 - Blocking]** `offlineTestOverrides` n'avait pas de moyen d'injecter un ImageStore enregistreur ; ajout du paramètre optionnel `imageStore`.

## Verification
`flutter test` complet : seul l'échec connu `widget_test.dart` (Counter smoke). `flutter analyze` : aucun problème dans les fichiers modifiés.

## Self-Check: PASSED
