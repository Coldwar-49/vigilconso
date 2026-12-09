---
phase: 07-syst-me-de-design
plan: 05
subsystem: ui
tags: [flutter, design-system, search, filters]
requires:
  - phase: 07-03
    provides: RappelCard, AppChip, AppButton, AppCard, tokens
provides:
  - Recherche et panneau de filtres migrés vers le design system
  - Garde style_scan pour search_screen.dart et filter_panel.dart
affects: [07-06, 07-07, 07-08, 07-09]
key-files:
  modified:
    - lib/screens/search_screen.dart
    - lib/widgets/filter_panel.dart
  created:
    - test/design/style_scan_search_test.dart
requirements-completed: [DSGN-01, DSGN-03, DSGN-04]
duration: 25min
completed: 2026-12-06
---

# Phase 7 Plan 05 : Recherche et filtres sur le design system

Recherche et panneau de filtres utilisent RappelCard, AppChip, AppButton, AppCard et les tokens ; la carte dupliquée et `_riskColor` / `_timeAgo` sont supprimés.

## Tâches
1. Carte partagée RappelCard dans `_buildRappelCard` (animations et marquage lu conservés), suppression de `_riskColor`, `_timeAgo`, du placeholder d'image et des imports inutiles (`intl`, `image_utils`, `offline_image`) : d8a398c
2. Puces actives et de tri en AppChip, `Réessayer` en AppButton, shimmer en AppCard, textes/espacements/rayons en tokens : 2022236 (inclut la correction de l'échappement `\n` du test de garde)
3. filter_panel : AppChip (puces de risque avec icône et couleur du niveau via `RiskLevel.fromText` / `riskColors`), AppButton `expand`, tokens : dc1ed71

## Vérification
`flutter analyze` : 0 issue. Tests verts : style_scan_search (2), search_screen, search_offline, filter_logic, rappel_list_freshness, list_fil_status.

## Déviations
- [Rule 1 - Bug] Le test de garde créé en tâche 1 avait un `\n` mal échappé (fichier invalide) ; corrigé en tâche 2.
- [Rule 3] La règle « Colors\. » de style_scan donne un faux positif sur `riskColors.colorFor` : valeur stockée dans une variable locale `rc` (`rc.colorFor(...)`) dans filter_panel.dart.
- Les `fontSize` 12/14 des TextButton et `OutlineInputBorder` conservés tels quels hors fontSize (aucune autre logique modifiée).

## Known Stubs
Aucun.

## Self-Check: PASSED
