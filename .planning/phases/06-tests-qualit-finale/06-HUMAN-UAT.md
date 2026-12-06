---
status: partial
phase: 06-tests-qualit-finale
source: [06-VERIFICATION.md]
started: 2026-12-06
updated: 2026-12-06
---

## Current Test

[awaiting human testing]

## Tests

### 1. CR-01 : adresse e-mail de contact
expected: `lib/screens/about_screen.dart:87` affiche `vigilconso@gmail.com` (aujourd'hui « gamil »).
result: [pending]

### 2. CR-02 : `_toggleNotifications` robuste
expected: `home_screen.dart:662-671` gère `mounted` et les erreurs (`try/catch/finally`) ; le bouton n'est jamais bloqué après une erreur.
result: [pending]

### 3. Prérequis store (06-RELEASE-READINESS.md)
expected: décisions utilisateur prises sur l'applicationId (`com.example.vigilconso`), le keystore de release, la version et les licences SDK.
result: [pending]

### 4. UAT manuelle phase 5 sur appareil Android
expected: les 5 tests non exécutés de la phase 5 sont passés sur appareil.
result: [pending]

## Summary

total: 4
passed: 0
issues: 0
pending: 4
skipped: 0
blocked: 0

## Gaps
