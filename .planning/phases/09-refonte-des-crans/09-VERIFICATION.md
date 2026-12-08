---
phase: 09-refonte-des-crans
verified: 2026-12-08T00:00:00Z
status: human_needed
score: 4/4 critères de la feuille de route vérifiés au niveau du code
overrides_applied: 0
human_verification:
  - test: "Parcourir sur un appareil, en thème clair puis sombre : liste par catégorie, filtres, recherche, détail, Fil, abonnements, liste d'un suivi, favoris, scanner, À propos, contact, onboarding"
    expected: "Même identité partout (cartes, puces, en-têtes, boutons), textes lisibles, pas de chevauchement ni de débordement"
    why_human: "Rendu visuel ; aucun contrôle sur appareil n'a été fait pendant la phase"
  - test: "À 360 dp, texte système à 130 % puis 200 % : accueil (en-tête « Catégories », repli sous la barre d'état), liste, recherche, détail, onboarding ; image du détail en plein écran"
    expected: "Rien de tronqué ni sous la barre d'état ; bouton « Fermer » accessible"
    why_human: "Les tests simulent les tailles, pas l'appareil réel"
  - test: "Scanner un vrai code-barres (produit rappelé et non rappelé), puis revenir avec la flèche retour pendant une lecture"
    expected: "Un seul écran se ferme, le résultat reste affiché, la légende est lisible sur l'image caméra (WR-05)"
    why_human: "Caméra et détections répétées"
  - test: "Liste par catégorie : aller en page 2, taper une recherche donnant moins de 10 résultats (CR-01)"
    expected: "Les résultats annoncés sont affichés"
    why_human: "Correctif de logique signalé « à confirmer à la main »"
  - test: "En mode avion, sans cache : ouvrir une catégorie, la recherche (texte, puis filtres seuls) et le Fil ; rétablir le réseau et réessayer (WR-01 à WR-04)"
    expected: "Erreur affichée sans longue attente ; aucune bascule vers tous les rappels sous un titre de catégorie ; « Réessayer » recharge"
    why_human: "Comportement réseau réel ; le réessai automatique est désormais désactivé"
  - test: "Ouvrir une fiche dont les consignes contiennent des virgules"
    expected: "Les consignes restent compréhensibles"
    why_human: "IN-01 (antérieur, non corrigé) : le découpage sur les virgules donne une coche à chaque fragment ; décision à prendre"
---

# Phase 9 : Refonte des écrans, rapport de vérification

**Objectif :** tous les écrans de l'app, au-delà de l'accueil, adoptent le nouveau design de façon cohérente.
**Vérifié le :** 2026-12-08
**Statut :** human_needed
**Nouvelle vérification :** non, première vérification

L'objectif est atteint au niveau du code et je n'ai trouvé aucun manque bloquant. Il reste le contrôle sur appareil.

## Atteinte de l'objectif

### Critères de la feuille de route

| # | Critère | Statut | Preuves |
|---|---------|--------|---------|
| 1 | Listes, filtres et recherche au nouveau design | VERIFIED | `rappel_screen.dart` : `RappelCard`, `StateMessage`, `AppChip`, `ContentWidth` ; `search_screen.dart` : cartes partagées, squelette, `Badge` des filtres, « Recherches récentes » ; `SearchScreen` ouvert depuis `home_screen.dart:160` |
| 2 | Détail d'un rappel au nouveau design | VERIFIED | Ordre des blocs conforme (`rappel_details_page.dart:157-168`), `RiskBadge`, barre d'actions avec un seul « Partager » |
| 3 | Abonnements, « Mes alertes » et favoris au nouveau design | VERIFIED | `alertes_screen.dart` (cartes, « Réessayer » ligne 113), `mes_alertes_screen.dart`, `follow_rappels_screen.dart`, `favorites_screen.dart` (liste de `RappelCard`, bouton destructif) |
| 4 | Scanner et résultat, À propos, contact, onboarding au nouveau design | VERIFIED | `barcode_scanner.dart`, `scan_result_view.dart` (une `AppCard` par rappel), `about_screen.dart` (3 cartes), `contact_screen.dart` (`loading: _isSending`), `onboarding_screen.dart` (défilable) |

### must_haves des 8 plans

Aucun des 38 « truths » n'est en échec. Le niveau de preuve est la lecture ciblée du code, des recherches de motifs et la suite de tests verte. Je n'ai pas relu le corps des tests de la phase : les affirmations de mise en page (360 dp, 115 à 200 %, 640 de large) reposent sur leur réussite.

| Plan | Truths | Statut |
|------|--------|--------|
| 09-01 composants communs | 4 | VERIFIED |
| 09-02 carte partagée | 5 | VERIFIED |
| 09-03 correctifs de l'accueil | 4 | VERIFIED |
| 09-04 liste, filtres, catégories | 5 | VERIFIED |
| 09-05 recherche | 5 | VERIFIED |
| 09-06 détail | 5 | VERIFIED |
| 09-07 alertes et favoris | 5 | VERIFIED |
| 09-08 scanner, À propos, contact, onboarding | 5 | VERIFIED |

### Artefacts

`gsd-sdk query verify.artifacts` : tous les artefacts déclarés passent. Ils sont aussi utilisés par les écrans (comptage des appels aux composants partagés dans `lib/screens`).

### Liens clés

`verify.key-links` signale des échecs dus au double échappement des motifs (« Invalid regex pattern », ou motif introuvable). Les liens concernés ont été contrôlés à la main et sont en place : par exemple `OfflineEmptyState()` (`follow_rappels_screen.dart:54`) et `invalidate(subscriptionProvider)` (`alertes_screen.dart:113`).

### Flux de données

Les clés lues par la fiche détail ont été comparées à un enregistrement de l'API publique `rappelconso-v2-gtin-trie` (un seul enregistrement). `conditionnements` existe, donc « Lots concernés » est alimenté. `conditionements` n'existe pas : le retrait de la ligne « Conditionnement » ne perd aucune information. La clé `nom_marque`, lue par la fiche, est absente de cet enregistrement.

### Vérifications exécutées

Sur un clone du dépôt (commit 41cf21f) dans le dossier temporaire, pour ne pas toucher aux fichiers non commités.

| Commande | Résultat | Statut |
|----------|----------|--------|
| `flutter analyze` | No issues found | PASS |
| `flutter test` | 780 réussis, 4 ignorés, aucun échec | PASS |

## Exigences

| Exigence | Plans | Statut | Preuve |
|----------|-------|--------|--------|
| SCRN-01 | 09-01, 02, 03, 04, 05, 08 | SATISFIED (visuel à confirmer) | Critère 1 |
| SCRN-02 | 09-06, 08 | SATISFIED (visuel à confirmer) | Critère 2 |
| SCRN-03 | 09-01, 02, 07, 08 | SATISFIED (visuel à confirmer) | Critère 3 |
| SCRN-04 | 09-08 | SATISFIED (visuel à confirmer) | Critère 4 |

Aucune exigence orpheline : `REQUIREMENTS.md` n'associe que SCRN-01 à SCRN-04 à la phase 9.

## Contrôle des commits de correction (83725d8 à 76ad23e)

J'ai lu le diff de `lib/` sur la plage 744eb34..76ad23e. Je n'y ai pas trouvé de régression, et l'analyse et les tests passent.

- CR-01 : page remise à 0 et bornée. Le bornage modifie `_currentPage` pendant le build sans `setState`, ce qui est sans effet visible d'après la lecture.
- WR-01 et WR-03 : changement de comportement voulu, plus de reprise automatique après un échec passager.
- WR-07 : correct en ligne (5 rappels affichés au plus, total du serveur) et en local (tout est affiché).
- WR-02, WR-05, WR-06, WR-08 : changements limités, rien à signaler.
- WR-04 : un cas résiduel subsiste (tableau ci-dessous).

## Points mineurs (non bloquants)

| Fichier | Constat | Gravité |
|---------|---------|---------|
| `lib/screens/search_screen.dart` | Déduit de la lecture, non reproduit : après l'échec d'une recherche par filtres seuls, retirer le dernier filtre laisse l'erreur affichée et « Réessayer » ne fait rien (retour anticipé de `_applyFiltersAndSearch`) | Avertissement |
| `lib/screens/search_screen.dart` | `_showingHistory` pourrait masquer les résultats d'une recherche par filtres seuls (déjà dans `deferred-items.md`, non reproduit) | Avertissement |
| `lib/widgets/scan_result_view.dart` | « 1 autres rappels trouvés. » (déjà dans `deferred-items.md`) | Information |
| `lib/widgets/first_launch_offline_view.dart` | Surcharge `fontWeight` locale et présentation différente de `StateMessage` ; à voir avec POLISH-01 | Information |
| `lib/screens/about_screen.dart` | Description inexacte et version en dur, inchangées comme prévu (POLISH-02) | Information |

Aucun marqueur TODO, FIXME, XXX ou TBD dans `lib/`.

## Éléments reportés

| Élément | Phase | Preuve |
|---------|-------|--------|
| Description et version d'À propos | 10 | Critère 2 de la phase 10 |
| États homogènes sur tous les écrans | 10 | Critère 1 de la phase 10 |

## Vérification humaine requise

Les six essais sont détaillés dans l'en-tête de ce fichier (`human_verification`) : rendu clair et sombre, texte agrandi, scanner réel, pagination filtrée, comportements hors ligne, découpage des consignes.

---

_Vérificateur : Claude (gsd-verifier)_
