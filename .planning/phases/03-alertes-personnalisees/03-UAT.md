---
status: partial
phase: 03-alertes-personnalisees
source: [03-01-SUMMARY.md, 03-02-SUMMARY.md, 03-03-SUMMARY.md, 03-04-SUMMARY.md]
started: 2026-12-04T00:00:00Z
updated: 2026-12-04T00:00:00Z
---

<!-- Code testé : arbre de travail au-dessus de 2af8284, avec corrections des gaps de 03-VERIFICATION.md non commitées. -->

## Current Test

[testing paused — 1 items outstanding]

## Tests

### 1. Démarrage à froid
expected: Après effacement des données, l'app démarre sans erreur, les rappels se chargent, l'onglet "Alertes" est présent avant "Scanner".
result: pass

### 2. Onglet Alertes sans abonnement
expected: L'onglet "Alertes" a deux sous-onglets "Fil" et "Abonnements". Sans abonnement, le Fil affiche "Aucun rappel pour vos abonnements" ; Abonnements affiche "Aucune marque suivie." et des puces de catégories non sélectionnées.
result: pass

### 3. Ajouter et retirer une marque
expected: Dans Abonnements, "+" ouvre "Suivre une marque". Après "Suivre", la marque apparaît dans la liste. L'icône corbeille la retire avec un message "Marque ... retirée". Ressaisir une marque déjà suivie (autre casse) ne crée pas de doublon.
result: pass

### 4. Suivre une catégorie
expected: Sélectionner une catégorie (ex. "Bébé / Enfant") la coche, et le Fil affiche des rappels de cette catégorie uniquement. La décocher les retire.
result: pass

### 5. Suivre une marque depuis une fiche rappel
expected: Sur une fiche rappel, l'icône cloche "Suivre cette marque" affiche "Marque ... suivie". Sans redémarrer l'app, la marque est dans Abonnements et le rappel apparaît dans le Fil.
result: pass

### 6. Fil indépendant de la catégorie consultée
expected: Après avoir consulté une autre catégorie dans la liste principale, le Fil d'Alertes affiche toujours les mêmes rappels suivis. Toucher un rappel ouvre sa fiche ; tirer vers le bas actualise le Fil.
result: issue
reported: "j'ai cliqur sur plusieurs l'application a mis du temps pour l'afficher dans le fil et cliquant sur abonnnement et fil la liste est apparu"
severity: minor

### 7. Abonnements conservés après redémarrage
expected: Après fermeture complète puis relance, les marques et catégories suivies sont toujours là et le Fil se remplit.
result: pass

### 8. Indicateur de cache
expected: En rouvrant la liste des rappels moins de 5 minutes après un chargement, un bandeau "Données en cache — tirez pour actualiser" s'affiche. Après avoir tiré pour actualiser, il disparaît.
result: pass

### 9. Filtrage des notifications push au premier plan
expected: Sur un appareil avec un App ID OneSignal réel, abonné à une catégorie seulement, app ouverte : un push dont les données correspondent s'affiche, un push non correspondant ne s'affiche pas.
result: blocked
blocked_by: physical-device
reason: "bloqué"

## Summary

total: 9
passed: 7
issues: 1
pending: 0
skipped: 0
blocked: 1

## Gaps

- truth: "L'app démarre sans erreur au premier lancement (test 1, Windows)"
  status: fixed
  reason: "Constaté au lancement : MissingPluginException OneSignal#requestPermission avant runApp, aucune fenêtre"
  severity: blocker
  test: 1
  root_cause: "notification_service_mobile.dart est aussi compilé sur desktop, où OneSignal n'a pas de plugin"
  artifacts:
    - path: "lib/services/notification_service_mobile.dart"
      issue: "Aucune garde de plateforme"
  missing: []
  debug_session: ""
  fix: "Garde Android/iOS ajoutée (non commitée) ; fenêtre ouverte au relancement, test 1 confirmé par l'utilisateur"
- truth: "La liste \"Tous les rappels\" affiche les rappels les plus récents et s'actualise"
  status: fixed
  reason: "User reported: la liste des rappels tous les rappels ne se met pas a jour"
  severity: major
  test: null  # signalé pendant le test 5, qui reste en attente
  root_cause: "(1) refresh() appelé dans initState modifie un provider pendant le build et lève une exception (log). (2) fetchRappels n'envoie pas order_by : 100 rappels sur 6436, répartis du 2025-01-06 au 2026-12-04 (vérifié sur l'API). (3) Le bouton Actualiser n'utilise pas forceRefresh : cache de 5 min (lecture du code)."
  artifacts:
    - path: "lib/screens/rappel_screen.dart"
      issue: "_loadRappels() dans initState (l.56) ; FAB sans forceRefresh (l.528)"
    - path: "lib/providers/rappel_provider.dart"
      issue: "state = loading synchrone dans refresh() (l.31)"
    - path: "lib/services/rappel_service.dart"
      issue: "fetchRappels sans order_by=date_publication desc"
  fix: "Les trois points corrigés (non commités), test/rappel_list_freshness_test.dart ajouté ; confirmé par l'utilisateur"
  missing: []
  debug_session: ""
- truth: "La page 1 de la liste est visible dès la première ouverture"
  status: fixed
  reason: "User reported: a la premiere ouverture la page 1/10 est vide quand je passe a la page 2 et je reviens sur la page 1 la liste apparait"
  severity: major
  test: null
  root_cause: "L'animation d'apparition n'était lancée que par la pagination : cartes à opacité 0. En vérifiant : le chargement initial pouvait aussi écraser la catégorie demandée."
  artifacts:
    - path: "lib/screens/rappel_screen.dart"
      issue: "_staggerController jamais lancé après le chargement"
    - path: "lib/providers/rappel_provider.dart"
      issue: "Course entre build() et refresh()"
  missing: []
  debug_session: ""
  fix: "Corrigé (non commité), tests de régression ajoutés ; confirmé par l'utilisateur"
- truth: "Le Fil affiche rapidement les rappels suivis, sans changer de sous-onglet"
  status: failed
  reason: "User reported: j'ai cliqur sur plusieurs l'application a mis du temps pour l'afficher dans le fil et cliquant sur abonnnement et fil la liste est apparu"
  severity: minor
  test: 6
  root_cause: ""  # Non reproduit : 3 parcours testés (catégories depuis Abonnements ; marques ajoutées sous une fiche ; depuis un autre onglet), la liste arrive à chaque fois. API : environ 0,35 s.
  artifacts: []
  missing: []
  debug_session: ""
- truth: "Le Fil présente les rappels avec la même qualité visuelle que la liste principale"
  status: failed
  reason: "User reported: on pourra ameliorer le fil car une liste de produit comme ca ce n'ext pas beau"
  severity: cosmetic
  test: 6
  root_cause: "MesAlertesScreen affiche de simples ListTile (titre + marque), choix noté dans 03-02-SUMMARY.md"
  artifacts:
    - path: "lib/screens/mes_alertes_screen.dart"
      issue: "ListTile au lieu des cartes de la liste principale"
  missing:
    - "Extraire la carte de rappel de rappel_screen.dart (image, date, catégorie, risque) et la réutiliser dans le Fil"
  debug_session: ""
- truth: "Le bandeau de cache propose un geste qui fonctionne"
  status: failed
  reason: "Constaté dans le code (non signalé par l'utilisateur) : le bandeau dit \"tirez pour actualiser\" mais RappelListScreen n'a pas de RefreshIndicator"
  severity: minor
  test: 8
  root_cause: "Aucun RefreshIndicator dans lib/screens/rappel_screen.dart"
  artifacts:
    - path: "lib/screens/rappel_screen.dart"
      issue: "Pas de geste tirer pour actualiser"
  missing:
    - "Ajouter un RefreshIndicator (forceRefresh: true) ou changer le texte du bandeau, surtout pour desktop"
  debug_session: ""

## Hors périmètre

- Vu dans les logs au démarrage, non signalé par l'utilisateur : "RenderAspectRatio has unbounded constraints" (lib/screens/home_screen.dart:683).
