---
phase: 07-syst-me-de-design
plan: 09
status: complete
requirements-completed: [DSGN-01, DSGN-02, DSGN-03, DSGN-04]
key-files:
  created:
    - test/design/no_hardcoded_style_test.dart
  modified:
    - .planning/phases/07-syst-me-de-design/07-VALIDATION.md
    - lib/screens/search_screen.dart
    - lib/design/risk.dart
    - lib/screens/home_screen.dart
---

# Plan 07-09 : fermeture de la phase

## Livré
- Garde globale `no_hardcoded_style_test.dart` : scan de `lib/screens` et `lib/widgets`, unicité de la logique de risque, absence de `CC1421`, police Inter déclarée (3bbea73).
- `07-VALIDATION.md` à jour : `nyquist_compliant: true`, `wave_0_complete: true` (6e8586b).
- Suite complète : `flutter analyze` sans issue, 533 tests verts, 4 ignorés.

## Écarts
- `applyRiskFilter` (search_screen) dupliquait la logique de risque : il délègue maintenant à `RiskLevel.fromText`, qui reconnaît aussi `eleve` (grave) et `moderé` (modéré).
- Validation visuelle faite par l'utilisateur sur Windows (clair), puis corrections demandées sur l'accueil (3273885) :
  - les images des cartes d'alerte n'apparaissaient pas : l'accueil passait à `OfflineImage` une URL déjà proxifiée, proxifiée une seconde fois par le magasin d'images ; il passe maintenant l'URL brute, comme les autres écrans ;
  - cartes d'alerte deux fois plus étroites (`viewportFraction` 0,25), image au même ratio 2,64 ;
  - débordement de 5 px corrigé (zone de texte 112 px, espacement vertical réduit) ;
  - slogan remplacé par « Vos achats surveillés, votre famille protégée ».

## Validation utilisateur
Approuvée le 2026-12-06 après contrôle de l'accueil en thème clair. Le thème sombre n'a pas été commenté.

## Points ouverts
- L'icône de l'app et `assets/images/logo.png` peuvent encore être rouges (recoloration à planifier).
- Revue de code automatique de la phase non lancée.
