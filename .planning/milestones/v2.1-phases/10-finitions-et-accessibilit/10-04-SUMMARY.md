---
phase: 10-finitions-et-accessibilit
plan: 04
subsystem: ui
tags: [flutter, accessibilite, texte-agrandi, cibles-tactiles]

requires:
  - phase: 10-finitions-et-accessibilit
    provides: libellés sémantiques et cible « Réessayer » à 48 dp (10-03)
provides:
  - test/accessibility_screens_test.dart (matrice des écrans à 100 % et 200 %)
  - ProductSearchBar partagée par la liste et la recherche
affects: [10-05]

tech-stack:
  added: []
  patterns: [en-tête de liste défilant, OverflowBar pour les actions qui s'empilent, SelectionArea pour la copie]

key-files:
  created:
    - test/accessibility_screens_test.dart
    - lib/widgets/product_search_bar.dart
  modified:
    - lib/design/app_theme.dart
    - lib/design/widgets/section_header.dart
    - lib/screens/rappel_details_page.dart
    - lib/screens/rappel_screen.dart
    - lib/screens/search_screen.dart
    - lib/widgets/filter_panel.dart
    - lib/widgets/home/follow_summary_section.dart
    - lib/widgets/rappel_card.dart
    - lib/widgets/sync_status_bar.dart

key-decisions:
  - "La matrice tourne aussi à 100 % : à 200 % le texte agrandit les cibles et masque les défauts"
  - "SearchBar conservée ; son champ atteint 48 dp par l'interligne"
  - "POLISH-03 reste Pending jusqu'à la porte de fin de phase (10-05)"

patterns-established:
  - "Une cible n'est trop petite que si elle n'atteint 48 dp à aucune position de défilement"

requirements-completed: []

completed: 2026-12-08
---

# Phase 10 Plan 04 : texte agrandi et audit de tous les écrans

**Les écrans passent à 360x640, à 100 % et 200 %, sans débordement et avec les guides de cibles de 48 dp et de cibles libellées.**

## Réalisations

- Matrice de 19 cas à deux échelles (38 tests), défilée jusqu'en bas, avec textes longs et 12 rappels.
- Liste et recherche : compteur, tri, puces actives et mention hors ligne des résultats défilent avec la liste.
- Filtres : actions en `OverflowBar`, « Appliquer les filtres » au-dessus quand elles s'empilent.
- Barre de synchronisation : « Réessayer » passe sous le texte quand la place manque.
- Titres de carte sur 4 lignes à partir de 1,5 ; noms de suivi sur 2 lignes ; messages de validation sur 3 lignes ; pagination en `Flexible`.
- Barre basse de la fiche inchangée : pas de débordement, « Fiche officielle » tient sur deux lignes.

## Échecs relevés par la matrice (tâche 1)

Aucun débordement de mise en page. Échecs des guides :

| Écran | Échelle | Constat | Correction |
|-------|---------|---------|------------|
| Liste par catégorie | 100 et 200 % | zone tactile de la barre de recherche sans libellé | `Semantics(label: 'Recherche')` |
| Liste par catégorie | 100 % | champ de recherche de 24 dp de haut | interligne portant le champ à 48 dp |
| Recherche | 100 et 200 % | mêmes deux défauts (champ de 24 puis 32 dp) | idem |
| Fiche | 100 % | valeurs en `SelectableText` de 24 dp | `Text` sous `SelectionArea` |

Après corrections, une assertion ajoutée sur la fiche a montré le titre « Informations complémentaires » tronqué à 200 %.

## Commits

1. **Tâches 1 et 2** : `e5a1d40`. Un seul commit, comme le demande le plan : la matrice, rouge après la tâche 1, est commitée avec les corrections.

## Vérification

- `flutter test` : code de sortie 0, 902 réussis, 4 ignorés.
- `flutter analyze` : aucun problème.
- Captures des écrans à 200 % relues (fichiers temporaires, non commités).
- Rien n'a été essayé sur un appareil, avec TalkBack ou VoiceOver.

## Écarts par rapport au plan

- **[Règle 2] `SectionHeader` sans limite de lignes** : la limite de 2 lignes coupait un titre de section de la fiche. Fichier hors liste.
- **[Règle 3] `ProductSearchBar`** : nouveau fichier. `SearchBar` impose un champ réduit à la hauteur de ligne ; le widget partagé évite de répéter le contournement.
- **Matrice étendue** : exécutée aussi à 100 %, avec des cas en plus (fiche hors ligne, accueil hors ligne, caméra indisponible, confirmation d'effacement) et des assertions sur les corrections.

## Limite de la matrice

`androidTapTargetGuideline` juge trop petit un élément rogné par un en-tête épinglé ou une barre basse. La matrice mesure donc chaque nœud à toutes les positions de défilement et ne retient que ceux qui n'atteignent 48 dp à aucune. Aucun guide n'est désactivé ni aucun écran retiré. Le guide ignore aussi les éléments collés au bord de l'écran ; une barre d'état de 24 dp est simulée pour couvrir la barre du haut.

Le résultat de scan est atteint en fermant l'écran caméra avec un code : la détection réelle n'est pas jouée.

## Constats non corrigés (texte à 200 %)

Aucun ne fait échouer la matrice.

- Onglet « Abonnements » rogné sur la droite.
- Libellé de champ « Adresse e-mail » abrégé dans le formulaire de contact.
- Marque sur une ligne dans les cartes et description des catégories sur deux lignes, abrégées (marque entière sur la fiche).
- Dans les favoris, le badge de danger coupe les mots longs : la colonne est étroite à côté du cœur.

## Étape suivante

Prêt pour 10-05.

## Self-Check: PASSED

Les fichiers créés existent et le commit `e5a1d40` est dans l'historique.
