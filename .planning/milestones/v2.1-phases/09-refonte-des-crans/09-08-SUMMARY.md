---
phase: 09-refonte-des-crans
plan: 08
subsystem: ui
tags: [flutter, design-system, scanner, contact, onboarding]

requires:
  - phase: 09-refonte-des-crans
    provides: composants partagés et écrans refondus (09-01 à 09-07)
provides:
  - Scanner, résultat de scan, À propos, Contact et onboarding au nouveau design (SCRN-04)
  - Test « porte de phase » sur les sources (typographie, rouge du détail)
affects: [phase-10]

tech-stack:
  added: []
  patterns:
    - "Écran caméra en test : MobileScannerPlatform factice et canal des permissions simulé"
    - "Stack au-dessus de MobileScanner : StackFit.expand, le fond d'attente n'a pas de taille propre"

key-files:
  created:
    - test/scrn04_design_test.dart
    - .planning/phases/09-refonte-des-crans/deferred-items.md
  modified:
    - lib/widgets/scan_result_view.dart
    - lib/screens/barcode_scanner.dart
    - lib/screens/about_screen.dart
    - lib/screens/contact_screen.dart
    - lib/screens/onboarding_screen.dart

key-decisions:
  - "Résultat de scan : une carte par rappel, rouge réservé à l'en-tête, à l'icône et à la bordure"
  - "Champs du contact : bordure du thème (inputDecorationTheme), sans rayon local"

requirements-completed: [SCRN-01, SCRN-04]

duration: 12min
completed: 2026-12-08
---

# Phase 9 Plan 08: Scanner, À propos, Contact, onboarding et porte de phase Summary

**Résultat de scan en une carte par rappel, légende sur l'écran caméra, À propos et Contact en cartes, onboarding défilable à 200 %, puis porte de fin de phase verte**

## Performance

- **Duration:** environ 12 min
- **Completed:** 2026-12-08
- **Tasks:** 3
- **Files modified:** 6 (5 écrans et widgets, 1 test)

## Task Commits

1. **Tâche 1 : résultat de scan et scanner** - `b0e494a` (test), `f2ee520` (feat)
2. **Tâche 2 : À propos, Contact et onboarding** - `ab9541e` (test), `5c65534` (feat)
3. **Tâche 3 : porte de fin de phase** - `150e6b5` (test)

## Vérification

- `flutter test` : 764 réussis, 4 ignorés, 0 échec (642 au début de la phase)
- `flutter analyze` : No issues found
- `test/design/no_hardcoded_style_test.dart` : vert
- Critères grep des tâches 1 et 2 : conformes
- Balayage : aucune exception brute affichée trouvée (la seule correspondance, `value.toString()` dans la fiche détail, formate une donnée), aucun `headlineSmall` dans les écrans, aucun `fontWeight` dans les fichiers listés, aucun rouge d'erreur sur le détail
- Échecs RED constatés avant chaque implémentation (4 puis 4)
- Aucun contrôle visuel sur appareil ou émulateur ; la caméra est simulée dans les tests

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Légende de la caméra mal placée avec le Stack prévu**
- **Found during:** Tâche 1 (lecture du code de `mobile_scanner` 6.0.11)
- **Issue:** le fond d'attente de `MobileScanner` est sans taille sous contraintes lâches ; un `Stack` ajusté à son contenu se serait réduit avant le démarrage de la caméra
- **Fix:** `Stack(fit: StackFit.expand)`
- **Files modified:** lib/screens/barcode_scanner.dart
- **Commit:** f2ee520

Ajouts de test non prévus : message d'attente du scanner, écran caméra à 320 px et 200 %, message d'état du contact placé au-dessus du bouton.

## Points hors périmètre

Deux constats antérieurs au plan, non corrigés, consignés dans `deferred-items.md` :

- Scan hors ligne avec plus de 5 rappels : la ligne « {n} autres rappels trouvés. » annonce des rappels déjà affichés.
- Contact : `setState` après l'envoi sans vérification de `mounted`.

Reste aussi, de 09-07 : `alertesRappelsProvider` garde le réessai automatique de Riverpod.

## Next Phase Readiness

SCRN-01 à SCRN-04 livrés. La phase 10 reprend le texte descriptif et la version d'À propos (POLISH-02), inchangés ici.

## Self-Check: PASSED

Fichiers créés et modifiés présents, cinq commits de tâche présents dans l'historique.
