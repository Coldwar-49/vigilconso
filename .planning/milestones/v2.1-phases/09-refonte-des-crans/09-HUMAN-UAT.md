---
status: partial
phase: 09-refonte-des-crans
source: [09-VERIFICATION.md]
started: 2026-12-08
updated: 2026-12-08
---

## Current Test

[en attente des essais manuels]

## Tests

### 1. Parcourir tous les écrans en thème clair puis sombre
expected: nouveau design cohérent, textes et boutons lisibles
result: [pending]

### 2. Texte à 130 % et 200 % à 360 dp, repli de l'en-tête de l'accueil, image en plein écran
expected: aucun débordement ni contenu masqué
result: [pending]

### 3. Scanner un vrai code-barres, avec un retour arrière pendant la lecture
expected: un seul résultat, la page de vérification ne se ferme pas d'elle-même
result: [pending]

### 4. Liste par catégorie : depuis la page 2, recherche donnant moins de 10 résultats
expected: les résultats s'affichent, pas de liste vide
result: [pending]

### 5. Mode avion sans cache (catégorie, recherche, Fil), puis réessayer avec le réseau
expected: message d'erreur ou hors ligne, puis contenu après « Réessayer »
result: [pending]

### 6. Fiche dont les consignes contiennent des virgules
expected: consignes lisibles (découpage en fragments connu, IN-01, antérieur)
result: [pending]

## Summary

total: 6
passed: 0
issues: 0
pending: 6
skipped: 0
blocked: 0

## Gaps
