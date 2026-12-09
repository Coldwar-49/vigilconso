---
phase: 10-finitions-et-accessibilit
plan: 03
subsystem: ui
tags: [flutter, accessibilite, semantics, contraste]

requires:
  - phase: 10-finitions-et-accessibilit
    provides: categoryLabel (10-01), StateMessage commun aux écrans (10-02)
provides:
  - libellé unique des cartes (rappelSemanticLabel) et rôle bouton d'AppCard
  - AppBadge.semanticsLabel et OfflineImage.semanticLabel
  - annonces (liveRegion) des erreurs, du résultat de scan et du message de contact
  - test/semantics_test.dart
affects: [10-04, 10-05]

tech-stack:
  added: []
  patterns: [libellé unique avec textes visibles exclus, libellé d'image posé par frameBuilder]

key-files:
  created:
    - test/semantics_test.dart
  modified:
    - lib/design/widgets/app_card.dart
    - lib/design/widgets/app_badge.dart
    - lib/widgets/rappel_card.dart
    - lib/widgets/home/latest_alert_card.dart
    - lib/widgets/offline_image.dart
    - lib/widgets/local_image_io.dart
    - lib/widgets/local_image_web.dart
    - lib/widgets/state_message.dart
    - lib/widgets/scan_result_view.dart
    - lib/widgets/filter_panel.dart
    - lib/widgets/sync_status_bar.dart
    - lib/screens/rappel_details_page.dart
    - lib/screens/barcode_scanner.dart
    - lib/screens/main_screen.dart
    - lib/screens/search_screen.dart
    - lib/screens/onboarding_screen.dart
    - lib/screens/contact_screen.dart
    - test/design/contrast_test.dart
    - test/rappel_card_layout_test.dart
    - test/search_screen_design_test.dart

key-decisions:
  - "POLISH-03 reste Pending jusqu'à la porte de fin de phase (10-05)"
  - "Le libellé de la vignette est fusionné dans le nœud de la carte (une seule lecture)"

patterns-established:
  - "Un libellé de carte qui exclut les textes visibles doit tout dire, danger compris"

requirements-completed: []

duration: 15min
completed: 2026-12-08
---

# Phase 10 Plan 03 : lecteur d'écran, contraste et cibles tactiles

**Chaque carte de rappel est lue une seule fois comme un bouton, les images et boutons à icône ont un libellé, les erreurs et résultats sont annoncés.**

## Performance

- **Durée :** environ 15 min
- **Terminé :** 2026-12-08
- **Tâches :** 3

## Réalisations

- Cartes : libellé unique (titre, marque, date, catégorie, danger, « nouveau », « non lu »), parties vides omises ; le cœur des favoris reste un bouton distinct.
- Libellés : galerie de la fiche, plein écran, retour de la caméra, badge d'accueil, filtres actifs, position dans l'onboarding.
- Annonces : `StateMessage` d'erreur, résultat de scan, message d'envoi du contact. En-têtes : « Filtres », « Contactez-nous », titres de l'onboarding.
- Points inactifs de l'onboarding en `outline` ; « Réessayer » de la barre de synchronisation à 48 dp.
- Les nouveaux couples de contraste atteignent leur seuil : aucun token de couleur modifié.

## Commits

1. **Tâche 1 : cartes et badges** : `1d6fcd1`
2. **Tâche 2 : images, boutons, annonces, en-têtes** : `947c493`
3. **Tâche 3 : contraste et cible tactile** : `333bd63`

Les tests ont été vus en échec avant le code, sauf les couples de contraste, déjà conformes. Les phases RED et GREEN partagent un commit (consigne : un commit par tâche).

## Vérification

- `flutter test` : code de sortie 0, 864 réussis, 4 ignorés.
- `flutter analyze` : aucun problème.
- Rien n'a été essayé sur un appareil, avec TalkBack ou VoiceOver.

## Écarts par rapport au plan

- **[Règle 3] Libellé de la vignette** : un `Semantics` autour d'`OfflineImage` aurait aussi coiffé le repli (« Photo du produit » suivi d'« Image indisponible »). `OfflineImage` reçoit un paramètre `semanticLabel`, posé sur l'image réelle seulement par `frameBuilder`. Fichiers hors liste : `offline_image.dart`, `local_image_io.dart`, `local_image_web.dart` (`1d6fcd1`). La variante web n'est pas couverte par les tests.
- Tests existants mis à jour : `rappel_card_layout_test.dart` (nouveau libellé), `search_screen_design_test.dart` (infobulle « Filtres (actifs) »).

## À regarder sur appareil

- Ordre de lecture d'une carte : le libellé de la vignette est lu après le texte de la carte.
- Annonce effective des erreurs et du résultat de scan (le comportement des zones « live » varie entre Android et iOS).
- La barre de synchronisation en échec est plus haute qu'avant (bouton de 48 dp).

## Étape suivante

Prêt pour 10-04 (texte à 200 % et vérification des cibles tactiles écran par écran).

## Self-Check: PASSED

`test/semantics_test.dart` existe et les 3 commits sont dans l'historique.
