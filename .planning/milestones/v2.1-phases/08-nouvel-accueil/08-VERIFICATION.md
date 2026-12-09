---
phase: 08-nouvel-accueil
verified: 2026-12-07T00:00:00Z
status: human_needed
score: 38/38 must-haves verified
overrides_applied: 0
human_verification:
  - test: "Sur un appareil, ouvrir l'accueil et faire défiler, en thème clair puis sombre ; toucher la barre de recherche, saisir et valider"
    expected: "En-tête qui se replie sans à-coup, recherche toujours visible, icônes d'état lisibles, clavier sans saut ni perte de focus, indicateur de tirer-pour-actualiser visible"
    why_human: "Rendu visuel, fluidité et clavier réel"
  - test: "Toucher l'icône de scan de l'accueil, puis « Scanner un produit », accepter la permission caméra, scanner, revenir ; recommencer après mise en arrière-plan"
    expected: "La caméra démarre, le code est lu, le résultat s'affiche, retour sur l'accueil sans changement d'onglet"
    why_human: "Les tests vérifient seulement l'ouverture de BarcodeScannerPage ; l'onglet Scanner garde une seconde instance du scanner dans l'IndexedStack"
  - test: "Activer puis désactiver les notifications (carte d'accueil, interrupteur d'Alertes, réglages système), puis relancer l'app"
    expected: "Carte et interrupteur reflètent l'état réel, y compris dès le démarrage"
    why_human: "OneSignal réel ; la revue (IN-05) signale une course possible à la lecture initiale, non reproduite"
  - test: "Avec des suivis réels : ouvrir une fiche non lue depuis la liste d'un suivi, puis revenir ; vérifier aussi les rappels lus avant la mise à jour (CR-01)"
    expected: "Le compteur diminue de 1. Les rappels lus avant le correctif réapparaissent non lus (effet attendu, à accepter)"
    why_human: "Correctif de logique postérieur aux plans, signalé « à vérifier manuellement » dans 08-REVIEW-FIX.md"
  - test: "En mode avion, base vide puis base remplie : tirer pour actualiser sur l'accueil et sur la liste d'un suivi (WR-02, WR-03)"
    expected: "Erreur ou mention « non actualisé » au lieu d'un faux 0 ou de « Aucune alerte disponible. »"
    why_human: "Correctifs de logique à confirmer en conditions réelles"
  - test: "Valider les textes ajoutés par les correctifs : « Alertes non actualisées… », « Compteurs non actualisés… », « Liste non actualisée… », suffixe « , non actualisé »"
    expected: "Formulations acceptées au regard de l'UI-SPEC"
    why_human: "Choix rédactionnel"
  - test: "Décider du correctif des accents dans SubscriptionService.matchesSubscriptions"
    expected: "Correctif planifié (phase ou correctif rapide) ou limite acceptée explicitement"
    why_human: "Décision de périmètre ; aucune phase ultérieure de la feuille de route ne le couvre"
---

# Phase 8 : Nouvel accueil, rapport de vérification

**Objectif :** l'utilisateur trouve dès l'ouverture de l'app les actions et informations les plus utiles : chercher, voir les dernières alertes, scanner et suivre ses alertes.
**Statut :** human_needed
**Re-vérification :** non (initiale). Code vérifié à `6c6748c`, correctifs de 08-REVIEW-FIX.md inclus.

## Critères de succès de la feuille de route

| # | Critère | Statut | Preuve |
|---|---------|--------|--------|
| 1 | Recherche en avant, lancée en un geste | VERIFIED | `home_screen.dart` : `SliverPersistentHeader(pinned: true)` ; `HomeHeaderDelegate` garde le champ en bas de l'en-tête ; `_submitSearch` ouvre `SearchScreen(initialQuery:)`, qui lance `_performSearch` |
| 2 | Dernières alertes en cartes dès l'ouverture | VERIFIED | `_loadLatestRappels` appelé en `initState` (base locale, sinon API), 5 `LatestAlertCard` cliquables |
| 3 | Scan depuis l'accueil sans changer d'onglet | VERIFIED | Icône suffixe, `_openScanner` empile `BarcodeScannerPage`. La caméra démarre au second toucher (« Scanner un produit »), comme avant la phase |
| 4 | Résumé des suivis avec nouveautés par marque ou catégorie | VERIFIED (réserve accents) | `FollowSummarySection` -> `followSummaryProvider` -> un `followRappelsProvider` par suivi, 3 lignes au plus |

## Vérités des plans

| Plan | Vérités | Statut | Preuve |
|------|---------|--------|--------|
| 08-01 | 4/4 : requête par suivi ; compteur réactif aux lus ; inconnu jamais 0 ; bandeau du Fil non piloté | VERIFIED | Famille de providers à un élément, `revision.addListener` + `invalidateSelf`, `unread` nullable, `onSource` local |
| 08-02 | 3/3 : navigation partagée ; badge remis à zéro ; barre inchangée | VERIFIED | `navigationProvider`, `ref.listen` dans `MainScreen` et `AlertesScreen` |
| 08-03 | 5/5 : recherche épinglée ; saisie vide ignorée ; scan ; plus de badge de version ; en-têtes sans débordement | VERIFIED | Délégué, `trim` dans `_submitSearch`, `LayoutBuilder` de `SectionHeader`, tests dédiés |
| 08-04 | 4/4 : carte horizontale et « NOUVEAU » ; sans image ; rangée de catégories ; carte d'activation seule | VERIFIED | `latest_alert_card.dart`, `categories_row.dart`, `notifications_card.dart` |
| 08-05 | 4/4 : interrupteur ; visible même en erreur ; état partagé ; échec en français | VERIFIED | `SwitchListTile` hors de la branche abonnements, `notificationsProvider` |
| 08-06 | 5/5 : résumé ; liste d'un suivi ; invitation et « Voir tout » ; « — » et mention 30 jours ; compteur au retour | VERIFIED | Même provider et même `getRappelId` pour compteur et liste |
| 08-07 | 5/5 : ordre des blocs ; 5 cartes sans carrousel ni bandeau ; erreur confinée ; actualisation ; badge d'accueil | VERIFIED | `home_screen.dart` |
| 08-08 | 4/4 : parcours MainScreen ; recherche et scan ; carte pilotée par Alertes ; suite verte | VERIFIED | Tests d'intégration, exécution ci-dessous |

**Score :** 38/38 (4 critères et 34 vérités de plans).

## Artefacts, liens et flux de données

- Artefacts : `gsd-sdk query verify.artifacts` réussi sur les 8 plans.
- Liens : `verify.key-links` signale des échecs dus à l'échappement des motifs (double barre oblique inverse). Chaque lien signalé a été contrôlé à la lecture du code : tous sont câblés.
- Données : dernières alertes (base drift ou API), compteurs (API par suivi, repli drift, lus en SharedPreferences), notifications (passerelle OneSignal). Aucune valeur factice.
- `MainScreen` est bien l'écran racine (`main.dart`, onboarding) sous `ProviderScope`.

## Contrôles exécutés

| Contrôle | Résultat |
|----------|----------|
| `flutter analyze` | No issues found |
| `flutter test` | 642 réussis, 4 ignorés, 0 échec |
| Marqueurs TODO/FIXME dans les fichiers de la phase | aucun |

## Correctifs de revue (postérieurs aux plans)

CR-01, WR-01, WR-02 et WR-03 sont présents dans le code. Aucune régression des vérités ci-dessus. IN-01 à IN-05 restent ouverts.

## Exigences

| Exigence | Plans | Statut |
|----------|-------|--------|
| HOME-01 | 03, 07, 08 | SATISFIED |
| HOME-02 | 04, 05, 07 | SATISFIED |
| HOME-03 | 03, 07, 08 | SATISFIED |
| HOME-04 | 01, 02, 06, 07, 08 | SATISFIED, avec les réserves ci-dessous |

Aucune exigence orpheline.

## Avertissements

| Fichier | Constat | Impact |
|---------|---------|--------|
| `lib/services/subscription_service.dart` (`matchesSubscriptions`) | Comparaison sensible aux accents : un suivi « Nestle » écarte « Nestlé » | Compteur à 0 alors que des rappels existent ; touche aussi le Fil et les notifications. Antérieur à la phase, noté dans 08-08-SUMMARY, non planifié dans la feuille de route |
| `lib/providers/follow_summary_provider.dart` (IN-01) | Marque contenant `"` ou `\` : jamais de correspondance | Cas rare, même effet |
| `lib/services/rappel_service.dart` (`fetchSubscribedRappels`) | 100 résultats au plus par suivi | Compteur plafonné aux 100 rappels les plus récents ; décision 08-01 |

## Vérification humaine requise

Voir `human_verification` dans l'en-tête : en-tête et clavier sur appareil, scan réel, notifications réelles, lecture et compteurs (CR-01), modes hors ligne (WR-02, WR-03), textes ajoutés, décision sur les accents.

---

_Vérificateur : Claude (gsd-verifier)_
