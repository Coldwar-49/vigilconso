---
phase: 06-tests-qualit-finale
depth: standard
files_reviewed: 9
status: issues_found
findings:
  critical: 2
  warning: 6
  info: 4
  total: 12
---

# Revue de code — phase 06 (tests-qualit-finale)

Revue statique, sans exécution des tests. Rapport rédigé par l'orchestrateur à partir du retour du reviewer. CR-01 et CR-02 ont été revérifiés dans le code.

Fichiers : `lib/screens/{about,categories,home,onboarding}_screen.dart`, `test/{favorites_service,home_screen_states,rappel_details_page_states,rappel_list_screen_states,rappel_service_http}_test.dart`.

## Blockers

### CR-01 : adresse e-mail de contact erronée
`lib/screens/about_screen.dart:87` affiche `vigilconso@gamil.com` (« gamil » au lieu de « gmail »). Le texte est un `SelectableText` : les messages des utilisateurs partent vers une mauvaise adresse. Correctif : `vigilconso@gmail.com`, idéalement centralisée dans `AppConstants`.

### CR-02 : `_toggleNotifications` sans `mounted` ni `try/catch`
`lib/screens/home_screen.dart:662-671`. `setState` après `await` sans `mounted`. Si `subscribe()` ou `unsubscribe()` lève, `_isTogglingNotification` reste à `true` et le bouton reste désactivé. Correctif : `try/catch/finally` avec `if (mounted)`.

## Warnings

### WR-01 : `_loadLatestRappels` appelle `setState` sans `mounted` en entrée
`home_screen.dart:74, 103-106`. Après l'`await` de `_forceSync`, l'écran peut être détruit. Ajouter `if (!mounted) return;`.

### WR-02 : chargements concurrents
`home_screen.dart:103-106, 167-170`. « Rafraîchir » déclenche deux chargements (appel explicite et `ref.listen` sur `lastSuccessAt`) sans garde. Ajouter un jeton de génération ou un drapeau.

### WR-03 : une erreur de préférences fait échouer tout le carrousel
`home_screen.dart:86-96, 109-126`. Si `_countNewAlerts` ou `_saveLastSeenDate` lève, l'utilisateur voit « Impossible de charger les alertes » alors que les données sont chargées. Le test `home_screen_states_test.dart:83` fige ce comportement (`last_seen_alert_date: 12345`).

### WR-04 : future non attendu dans le test de JSON corrompu
`test/favorites_service_test.dart:59`. Utiliser `await expectLater(...)`. Le test fige aussi la fragilité de `getFavorites` (déjà signalée dans 06-RELEASE-READINESS.md).

### WR-05 : `parseDate('31/13/2026')` accepté, et un test fige ce comportement
`test/rappel_service_http_test.dart:125-128`. La date est normalisée en janvier 2027 au lieu d'être rejetée.

### WR-06 : casts et accès dynamiques fragiles dans la carte d'alerte
`home_screen.dart:408, 422-436`. `as String?` et `.isNotEmpty` sur du `dynamic`, paramètre `categorie` inutilisé, clé différente de celle des tests (`categorie_produit`).

## Infos

- **IN-01** : version incohérente (« 1.0.0 » dans À propos, « v1.1.0 » sur l'accueil) et description d'À propos inexacte (`about_screen.dart:50, 70`, `home_screen.dart:230`).
- **IN-02** : accents manquants dans `home_screen.dart` (« Protegez-vous », « Dernieres alertes », « Rafraichir », etc.).
- **IN-03** : tests peu discriminants (`runtimeType.toString()`, `findsWidgets`, test « map vide » sans assertion, `contains('42')`).
- **IN-04** : `categories_screen.dart` (liste reconstruite à chaque build, `Map<String, dynamic>` non typée) et `onboarding_screen.dart` (double appui possible sur « Passer » / « Commencer »).
