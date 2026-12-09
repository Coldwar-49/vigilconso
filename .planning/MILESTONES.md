# Milestones

## v2.1 Design (Shipped: 2026-12-09)

**Phases completed:** 5 phases, 33 plans, 32 tasks

**Key accomplishments:**

- Statut de lecture observable et compteur de non-lus par marque ou catégorie suivie, avec une requête API par suivi et un résumé trié
- navigationProvider Riverpod qui pilote l'IndexedStack de MainScreen et un TabController propre à AlertesScreen, pour ouvrir Alertes > Fil ou Abonnements sans page empilée
- En-tête sliver autonome (140 / 64 à 100 %) avec recherche épinglée et scan en suffixe, et repli de l'action de SectionHeader sous le titre à petite largeur ou grand texte.
- Carte horizontale des dernières alertes (vignette 80 x 80, badge « NOUVEAU » sur 7 jours), rangée compacte des catégories, table d'icônes et carte d'activation des notifications, pas encore branchées sur l'accueil
- notificationsProvider Riverpod sur une passerelle OneSignal injectable avec observateur, et interrupteur « Notifications des rappels » toujours visible dans Alertes > Abonnements
- Section d'accueil à 3 suivis triés avec compteurs de non-lus (« — » si inconnu, « 99+ » au-delà de 99) et page de liste d'un seul suivi sur le même provider
- Accueil en CustomScrollView : recherche et scan épinglés, suivis, 5 dernières alertes en cartes, catégories et carte de notifications ; carrousel, bandeau de dernière visite et grille de fonctionnalités supprimés
- 8 tests dans MainScreen prouvent le câblage de l'accueil : raccourcis vers Alertes, recherche et scan sans changement d'onglet, état des notifications partagé ; suite à 632 réussis et analyse sans problème
- StateMessage, ContentWidth (640) et bouton destructif ajoutés ; SectionHeader ne replie son action que faute de place (D-07-2)
- RappelCardLayout (vignette 80 à gauche, texte, action facultative) sert les listes et l'accueil, et le squelette de chargement adopte la même géométrie
- « Rafraîchir » montre son activité sans relance possible, le titre de l'en-tête ne passe plus sous la barre d'état et le texte indicatif de recherche tient à 360 dp
- La liste par catégorie utilise RappelCard et StateMessage sans texte d'exception à l'écran ; filtres et catégories passent aux SectionHeader, comportements inchangés.
- La recherche utilise un texte indicatif court, un Badge pour les filtres actifs, les cartes et squelettes partagés, SectionHeader et StateMessage, sans changement de comportement.
- Fiche détail au nouveau design : risque et consignes en tête, risque coloré par RiskBadge seul, libellés au-dessus des valeurs, un seul « Partager » en barre basse
- Fil, suivi, abonnements et favoris au nouveau design, avec cartes partagées, erreurs à texte fixe et actualisation possible sur toute liste vide
- Résultat de scan en une carte par rappel, légende sur l'écran caméra, À propos et Contact en cartes, onboarding défilable à 200 %, puis porte de fin de phase verte
- Les risques et consignes sont séparés sur « | » seulement (fiche, partage, carte), le badge de danger est neutre et entier, et les niveaux grave / modéré / faible ainsi que leur filtre n'existent plus.
- La fiche affiche les codes-barres, lots et dates de chaque produit avec leur vrai libellé, et les liens officiels s'ouvrent ou signalent l'échec.
- La pagination n'est plus recouverte à 360 dp, et une recherche sans résultat le dit sans prétendre que la catégorie est vide.
- Version 2.1.0 et À propos exacts, dates en dd/MM/yyyy, catégories accentuées, accords corrigés et textes Material en français.
- Chargement, vide, erreur et hors ligne reposent sur les composants partagés, de l'accueil au scanner.
- Chaque carte de rappel est lue une seule fois comme un bouton, les images et boutons à icône ont un libellé, les erreurs et résultats sont annoncés.
- Les écrans passent à 360x640, à 100 % et 200 %, sans débordement et avec les guides de cibles de 48 dp et de cibles libellées.
- Fondu de 200 ms entre les états et retour visuel sur le favori, tous les mouvements de l'application coupés quand le système le demande, et plus d'information masquée à 200 % sur les points relevés par 10-04.

Known deferred items at close: 8 (see STATE.md Deferred Items)

---

## v2.0 Recherche, alertes, offline et widget (Shipped: 2026-12-06)

**Phases completed:** 6 phases, 37 plans

**Key accomplishments:**

- **Recherche & filtres (phase 1)** : recherche globale, autocomplétion, historique, filtres risque / date / marque, tri et statut lu / non-lu.
- **Refactoring (phase 2)** : modèle `Rappel` typé, migration Riverpod, utilitaires image / date extraits, scanner passé sur l'API v2.1, formulaire de contact réel, OneSignal via `--dart-define`, écritures de favoris sérialisées.
- **Alertes personnalisées (phase 3)** : abonnements marques / catégories, fil « Mes alertes », filtrage des notifications push au premier plan.
- **Mode offline (phase 4)** : cache SQLite (drift), synchronisation en arrière-plan, bandeau d'état de synchro, repli local sur tous les écrans.
- **Widget Android (phase 5)** : widget du dernier rappel, ouverture directe de la fiche depuis le widget.
- **Tests & qualité (phase 6)** : 403 tests, `flutter analyze` à 0 issue, couverture mesurée de `RappelService` (87 %) et `FavoritesService` (99 %), rapport de préparation à la release.

**Known gaps / deferred at close** (voir STATE.md « Deferred Items » et `milestones/v2.0-MILESTONE-AUDIT.md`) :

- TECH-01 accepté avec écart : `dynamic` / `Map` subsiste dans la page de détail, l'accueil et les favoris ; typage complet reporté en v2.1.
- ALRT-03, WDGT-01 à WDGT-03 : code livré, validation sur appareil en attente.
- 10 éléments ouverts : 4 UAT partielles (phases 1, 3, 5, 6) et 6 vérifications `human_needed`.
- Release : identifiant `com.example.vigilconso`, signature en clé debug, licences SDK, pas de CI.

---
