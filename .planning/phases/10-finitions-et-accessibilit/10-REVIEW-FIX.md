---
phase: 10-finitions-et-accessibilit
fixed_at: 2026-12-08
review_path: .planning/phases/10-finitions-et-accessibilit/10-REVIEW.md
iteration: 1
findings_in_scope: 3
fixed: 3
skipped: 0
status: all_fixed
---

# Phase 10 : rapport de correction de la revue

**Périmètre :** WR-01, WR-02 et WR-03. Les points d'information IN-01 à IN-04 ne sont pas traités.

Chaque défaut a été reproduit par un test en échec avant d'être corrigé.

## Corrections

### WR-01 : clés en double dans `StateFade`

**Statut :** corrigé
**Commit :** `0dc248e`
**Fichiers :** `lib/widgets/state_fade.dart`, `test/motion_test.dart`
**Reproduction :** l'alternance a, b, a, b levait « Duplicate keys found ».
**Correction :** `transitionBuilder` sans clé. Deux contenus du même état peuvent désormais coexister pendant les 200 ms du fondu ; aucun contenu placé sous `StateFade` n'utilise de `GlobalKey`, de contrôleur dédié ou la caméra.

### WR-02 : résultats filtrés après retrait du dernier filtre

**Statut :** corrigé, comportement à confirmer à l'usage
**Commit :** `d557a12`
**Fichiers :** `lib/screens/search_screen.dart`, `test/search_screen_design_test.dart`
**Correction :** champ vide et plus aucun filtre : la recherche revient à son état initial (historique) et le filtre mémorisé est effacé. « Réinitialiser » suit le même chemin.
**Au-delà de la revue :** une réponse encore en vol au moment de la remise à zéro est ignorée, sinon elle réaffichait la liste filtrée.
**Non traité :** le bouton « Effacer » ne passe pas par ce chemin ; d'après la lecture du code, une réponse en vol peut encore réafficher des résultats après lui.

### WR-03 : « Réduire les animations » (iOS) à chaud

**Statut :** corrigé, à confirmer sur un appareil iOS
**Commit :** `28d9db4`
**Fichiers :** `lib/design/motion.dart`, `lib/widgets/shimmer_loading.dart`, `lib/screens/alertes_screen.dart`, `test/motion_test.dart`
**Correction :** `ReduceMotionObserver` observe `didChangeAccessibilityFeatures` pour les deux effets durables, le squelette et les onglets d'Alertes (seconde option proposée par la revue). Les autres usages de `reduceMotionOf` ne sont pas abonnés au réglage et le relisent à leur prochaine reconstruction ou animation.

## Contrôles

Sur `main` au commit `28d9db4` :

| Contrôle | Résultat |
|----------|----------|
| `flutter test` | code 0, 936 réussis, 4 ignorés (930 avant les corrections) |
| `flutter analyze` | aucun problème |

`10-VERIFICATION.md` porte sur le commit `71ea5b6` : son avertissement 6 décrit l'état antérieur à ces corrections.

---

_Correcteur : Claude (gsd-code-fixer)_
