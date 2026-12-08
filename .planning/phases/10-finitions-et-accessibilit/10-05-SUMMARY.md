---
phase: 10-finitions-et-accessibilit
plan: 05
subsystem: ui
tags: [flutter, animations, accessibilite, reduire-les-animations, texte-agrandi]

requires:
  - phase: 10-finitions-et-accessibilit
    provides: états communs (10-02) et matrice des écrans à 200 % (10-04)
provides:
  - reduceMotionOf(context) et kFadeDuration (lib/design/motion.dart)
  - StateFade, fondu partagé entre états
  - ReducibleTransitionsBuilder (transitions de page coupées à la demande)
  - largeTextOf(context) pour les mises en page à texte très agrandi
affects: [vérification de la phase 10, recette sur appareil]

tech-stack:
  added: []
  patterns:
    - "Tout mouvement consulte reduceMotionOf"
    - "Fondu clé sur le type d'état, jamais sur les données, sous PullToRefresh"
    - "itemBuilder lisant une copie locale de la liste"

key-files:
  created:
    - lib/design/motion.dart
    - lib/widgets/state_fade.dart
    - test/motion_test.dart
  modified:
    - lib/design/app_theme.dart
    - lib/design/app_typography.dart
    - lib/screens/ (accueil, liste, recherche, Fil, suivi, Alertes, favoris, scanner, fiche, onboarding, catégories, contact)
    - lib/widgets/rappel_card.dart
    - lib/widgets/shimmer_loading.dart
    - lib/widgets/home/follow_summary_section.dart

key-decisions:
  - "Mouvement réduit : au retour, la page quittée disparaît aussitôt au lieu de rester figée le temps de la transition"
  - "À partir d'un texte à 150 %, les mises en page serrées s'aèrent plutôt que d'abréger"

requirements-completed: [POLISH-04, POLISH-01, POLISH-02, POLISH-03]

duration: 26min
completed: 2026-12-08
---

# Phase 10 Plan 05 : animations sobres et porte de fin de phase

**Fondu de 200 ms entre les états et retour visuel sur le favori, tous les mouvements de l'application coupés quand le système le demande, et plus d'information masquée à 200 % sur les points relevés par 10-04.**

## Réalisations

- Règle unique `reduceMotionOf` : « Supprimer les animations » (Android) ou « Réduire les animations » (iOS).
- Réduit : pages, squelettes, « Revenir en haut », « Suivant », points de page, onglets, fondus et cœur sont instantanés.
- `StateFade` sur les neuf zones prévues ; apparition en cascade des cartes supprimée.
- Texte à 200 % : badge de danger sur toute la largeur de la carte, onglet « Abonnements » et libellé « Adresse e-mail » entiers, marque, catégorie et description de catégorie non abrégées.

## Commits

1. **Tâche 1, règle de réduction** : `c579fb8`
2. **Tâche 2, fondu et favori** : `58855d1`
3. **Correctifs à 200 % (demandés en plus du plan)** : `8f9458c`
4. **Tâche 3, porte de phase** : `826cc71`

## Porte de fin de phase

- `flutter test` : code de sortie 0, 930 réussis, 4 ignorés.
- `flutter analyze` : aucun problème.
- `pubspec.yaml` sur la phase : seule dépendance ajoutée `flutter_localizations` ; version `2.1.0+3`.
- Aucun « RiskLevel » dans `lib/`.
- Les fichiers non commités préexistants le sont toujours.
- POLISH-01 à POLISH-04 cochées sur la foi des tests automatiques ; les contrôles sur appareil restent à faire.

## Écarts par rapport au plan

- **[Règle 1] Retour avec mouvement réduit** : avec la seule animation « terminée », la page quittée restait affichée pendant toute la transition. Elle reçoit l'animation « annulée » au retour, hors geste.
- **[Règle 1] Historique de recherche** : copie locale dans son `itemBuilder`, comme pour les résultats.
- **Correctifs à 200 %** : ajoutés à la demande de l'orchestrateur, dans un commit séparé.
- **Tests adaptés** : `app_theme_test` (builders enveloppés), `rappel_list_freshness_test`, `rappel_list_screen_states_test` et `search_screen_design_test` (fin du fondu), `home_blocks_test` (carte placée dans une zone défilante, comme dans l'application, car la marque n'est plus limitée à 200 %).
- **TDD** : un commit par tâche, test et code ensemble. Pour les tâches 1 et 2, aucune exécution en échec préalable n'a été faite ; le test « liste vidée pendant le fondu » a été vérifié après coup (il échoue avec `RangeError` sans la copie locale). Les tests des correctifs à 200 % ont d'abord échoué.

## Non vérifié par les tests, à faire sur appareil

Rien de ce qui suit n'est validé.

- TalkBack sur une carte et sur la fiche.
- Texte à 200 % réglé dans le système.
- « Supprimer les animations » (Android) et « Réduire les animations » (iOS).
- Geste de retour iOS.
- Sélecteur de période en français.
- Nom « VigilConso » sous l'icône.
- Ouverture des liens officiels (laissé par 09.1, à contrôler sur Android 11+).
- Aspect des fondus, du cœur et des nouvelles dispositions à 200 %.

## Limites

- Un changement de « Réduire les animations » (iOS) pendant que l'application est ouverte n'est pris en compte qu'à la prochaine reconstruction de l'écran concerné.
- Les effets propres à Material (encre, feuilles, dialogues, messages, indicateurs de progression) sont inchangés, comme prévu.

## Points différés

- Suivis insensibles aux accents (`SubscriptionService.matchesSubscriptions`), à planifier avant publication.
- Retour système en image plein écran, qui quitte probablement la fiche.
- « © 2025 » dans les mentions.
- Catégorie brute dans le widget Android.

## Known Stubs

Aucun.

## Self-Check: PASSED

Les fichiers créés existent et les commits `c579fb8`, `58855d1`, `8f9458c` et `826cc71` sont dans l'historique.
