---
status: partial
phase: 05-widget-home-screen
source: [05-01-SUMMARY.md, 05-02-SUMMARY.md, 05-03-SUMMARY.md, 05-04-SUMMARY.md, 05-05-SUMMARY.md, 05-06-SUMMARY.md]
started: 2026-12-06T14:17:59Z
updated: 2026-12-06T14:17:59Z
---

## Current Test

[testing complete]

## Tests

### 1. Ajouter le widget depuis le sélecteur Android
expected: Le widget « VigilConso — Dernier rappel » apparaît dans le sélecteur (3x1, redimensionnable) et s'ajoute à l'écran d'accueil.
result: skipped
reason: skip

### 2. Affichage du dernier rappel (clair/sombre)
expected: Après une synchro dans l'app, le widget affiche titre, catégorie et date du rappel le plus récent, lisibles en thème clair et sombre.
result: skipped
reason: skip

### 3. Clic sur le widget (app fermée puis ouverte)
expected: Un appui ouvre la fiche du rappel affiché (à froid comme à chaud) ; le retour ramène à l'accueil de l'app.
result: blocked
blocked_by: physical-device
reason: "blocked: pas d'appareil"

### 4. État vide
expected: Sans aucun rappel en base, le widget affiche un état vide et un appui ouvre l'accueil de l'app.
result: blocked
blocked_by: physical-device
reason: "blocked: pas d'appareil"

### 5. Mise à jour en arrière-plan
expected: Après un cycle de synchro de fond (ou une synchro ignorée au premier plan), le widget reflète le dernier rappel sans réouverture de l'app, dates en français.
result: blocked
blocked_by: physical-device
reason: "blocked: pas d'appareil"

## Summary

total: 5
passed: 0
issues: 0
pending: 0
skipped: 2
blocked: 3

## Gaps

[none yet]
