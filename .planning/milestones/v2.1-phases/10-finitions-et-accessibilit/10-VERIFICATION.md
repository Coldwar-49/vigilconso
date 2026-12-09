---
phase: 10-finitions-et-accessibilit
verified: 2026-12-08T18:41:07Z
status: human_needed
score: 4/4 critères de succès vérifiés (par le code et les tests, aucun essai sur appareil)
overrides_applied: 0
human_verification:
  - test: "Parcourir avec TalkBack (et VoiceOver) l'accueil, une liste, la fiche et le scanner"
    expected: "Chaque carte lue une seule fois comme un bouton, libellé de vignette à une place acceptable, erreurs et résultat de scan annoncés"
    why_human: "Les tests vérifient l'arbre sémantique, pas l'ordre ni les annonces réelles du lecteur d'écran"
  - test: "Régler la taille du texte du système à 200 % et parcourir les écrans, en clair et en sombre"
    expected: "Écrans utilisables ; les abréviations listées dans les avertissements sont acceptables"
    why_human: "Utilisabilité et rendu ; les tests ne détectent que les débordements et les cibles"
  - test: "Activer « Supprimer les animations » (Android) puis « Réduire les animations » (iOS)"
    expected: "Ni fondu, ni glissement de page, ni squelette animé, ni défilement animé ; le geste de retour iOS fonctionne"
    why_human: "Le réglage système réel n'est que simulé dans les tests"
  - test: "Animations actives : observer les fondus d'état, le cœur de la fiche et les transitions de page"
    expected: "Mouvement sobre, sans clignotement ni saut de mise en page"
    why_human: "Appréciation visuelle"
  - test: "Vérifier le sélecteur de période, les boutons retour et le nom sous l'icône"
    expected: "Textes Material en français, nom « VigilConso »"
    why_human: "Rendu natif"
  - test: "Vue caméra : refuser l'autorisation, puis tirer pour actualiser sur l'accueil, y compris depuis un bouton"
    expected: "« Caméra non autorisée » affiché comme une erreur ; l'actualisation se déclenche"
    why_human: "Caméra et gestes réels"
---

# Phase 10 : Finitions et accessibilité, rapport de vérification

**Objectif :** L'app est homogène dans ses états, correctement rédigée, accessible à tous et agréable grâce à des animations sobres.
**Statut :** human_needed
**Re-vérification :** non, vérification initiale.

Code vérifié au commit `71ea5b6`. Les corrections de revue, en cours dans une branche `review-fix-10` pendant cette vérification, ne sont pas couvertes.

Aucun manque bloquant trouvé. Les contrôles sur appareil restent à faire. POLISH-01 à 04 sont cochées dans REQUIREMENTS.md sur la seule base des tests automatiques.

## Critères de succès

| # | Critère | Statut | Preuves |
|---|---------|--------|---------|
| 1 | Mêmes états de chargement, vide et erreur sur tous les écrans | VÉRIFIÉ | `StateMessage`, `OfflineEmptyState` et `RappelCardShimmer` utilisés par accueil, liste, recherche, Fil, suivi, favoris, abonnements et scanner. Erreurs à texte fixe, exception réservée à `debugPrint`. `ScannerCameraError` branché sur `errorBuilder`. `test/states_consistency_test.dart` |
| 2 | Libellés accentués, version cohérente, À propos exact | VÉRIFIÉ | `pubspec.yaml` 2.1.0+3, `AppConstants.appVersion` affichée par À propos et comparée par `test/app_version_test.dart`. Aucune version sur l'accueil (D-07). Description D-02 mot pour mot, e-mail seul. Recherche de chaînes non accentuées : aucun libellé affiché fautif relevé. Délégués `fr_FR` branchés dans `main.dart` |
| 3 | Contraste AA, cibles de 48 dp, texte agrandi, lecteur d'écran | VÉRIFIÉ (automatique) | `test/accessibility_screens_test.dart` (360x640, 100 % et 200 %, cibles et libellés), `test/design/contrast_test.dart` (couples clairs et sombres), `test/semantics_test.dart`. Boutons à icône avec infobulle |
| 4 | Animations sobres, réduites à la demande | VÉRIFIÉ | `reduceMotionOf` appliqué aux fondus, transitions de page, squelettes, cœur, points de page, « Suivant », « Revenir en haut » et onglets. Aucune autre animation propre à l'application trouvée dans `lib/`. `StateFade` sur les zones d'état. `test/motion_test.dart` |

Les vérités des cinq PLAN (version, dates, singulier, états hors ligne, historique de recherche, cartes lues une fois, « Réessayer » à 48 dp, en-têtes défilants, fondu, favori) sont couvertes par ces critères et par la suite de tests. Les deux points ouverts de `09-refonte-des-crans/deferred-items.md` sont traités.

## Liens clés

| De | Vers | Statut |
|----|------|--------|
| `about_screen.dart` | `AppConstants.appVersion` | CÂBLÉ |
| `main.dart` | `GlobalMaterialLocalizations.delegates` | CÂBLÉ |
| `home_screen.dart` | composants d'état partagés | CÂBLÉ |
| `rappel_card.dart` | libellé unique d'`AppCard` | CÂBLÉ |
| `state_fade.dart`, `app_theme.dart` | `reduceMotionOf` | CÂBLÉ |

## Contrôles exécutés

| Contrôle | Résultat |
|----------|----------|
| `flutter analyze --no-pub` | aucun problème |
| `flutter test --no-pub` | code 0, 930 réussis, 4 ignorés |
| Sonde sur une copie hors du dépôt : matrice des écrans avec thème sombre à 100 %, `textContrastGuideline` et détection des textes coupés | aucun débordement ni défaut de cible ; voir ci-dessous |

**Contraste signalé par la sonde.** `textContrastGuideline` a signalé quelques textes (catégories de l'accueil, slogan, mentions de la fiche). Les couples de couleurs recalculés sont conformes : `onSurfaceVariant` sur blanc 8,07 ; slogan de l'en-tête au minimum 4,80 en clair et 5,44 en sombre. J'attribue ces signalements à l'échantillonnage de pixels (petits textes, éléments masqués par l'en-tête, dégradé). C'est une interprétation, à confirmer à l'œil.

## Exigences

| Exigence | Statut |
|----------|--------|
| POLISH-01 | satisfaite |
| POLISH-02 | satisfaite |
| POLISH-03 | satisfaite par les tests, à confirmer sur appareil |
| POLISH-04 | satisfaite par les tests, à confirmer sur appareil |

Aucune exigence de la phase n'est orpheline.

## Avertissements (non bloquants)

1. **Textes encore abrégés à 200 %** (données d'essai longues) : titres de barre « Détail du rappel » et « Vérification des rappels » ; nom de suivi « Équipements de communication » et marque longue dans le résumé des suivis ; slogan de l'accueil ; textes indicatifs des champs ; titres de rappel au-delà de 4 lignes sur les cartes. La matrice ne les fait pas échouer.
2. **Image en plein écran :** aucun `PopScope` dans `lib/`, le retour système quitte donc probablement la fiche au lieu de fermer l'image. Signalé comme différé par 10-05.
3. **À propos :** la mention « © 2025 » est restée.
4. **Hors périmètre, différés :** catégorie brute dans le widget Android ; suivis sensibles aux accents (à traiter avant publication).
5. La matrice d'accessibilité du dépôt ne tourne qu'en thème clair.
6. **Revue de code (`10-REVIEW.md`), non reproduite ici :** WR-01, `StateFade` peut produire des clés en double si l'état change trois fois en moins de 200 ms (critère 4) ; WR-03, « Réduire les animations » d'iOS activé en cours d'utilisation n'est pris en compte qu'à la reconstruction suivante (critère 4, limite aussi notée par 10-05) ; WR-02, retirer le dernier filtre sans texte laisse les résultats filtrés (défaut antérieur à la phase, hors critères).

---

_Vérificateur : Claude (gsd-verifier)_
