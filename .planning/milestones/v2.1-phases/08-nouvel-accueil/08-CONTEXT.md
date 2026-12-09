# Phase 8: Nouvel accueil - Context

**Gathered:** 2026-12-07
**Status:** Ready for planning

<domain>
## Phase Boundary

Refondre l'écran d'accueil pour que l'utilisateur trouve dès l'ouverture : la recherche, le scan, le résumé de « Mes alertes suivies » et les dernières alertes (HOME-01 à HOME-04). La refonte des autres écrans est la phase 9 ; les états homogènes, l'accessibilité AA et les animations sont la phase 10.

</domain>

<decisions>
## Implementation Decisions

### En-tête, recherche et scan
- **D-01:** Garder l'en-tête en dégradé avec le nom et le slogan, en version **compacte**. **Retirer le badge « v1.1.0 »** (la version reste dans À propos).
- **D-02:** La **barre de recherche reste fixée en haut** au défilement ; l'en-tête se replie.
- **D-03:** Le scan est une **icône au bout de la barre de recherche**. Le bouton « Scanner un produit » sous la barre disparaît.

### Ordre et contenu de la page
- **D-04:** Ordre sous la recherche : 1) Mes alertes suivies, 2) Dernières alertes, puis les catégories et, le cas échéant, la carte de notifications.
- **D-05:** Catégories : **rangée compacte** d'icônes défilantes ; le bouton pleine largeur « Toutes les catégories » devient un lien discret.
- **D-06:** **Supprimer la grille « Fonctionnalités »**.
- **D-07:** Carte « Alertes instantanées » visible **seulement tant que les notifications sont désactivées**. La désactivation passe dans l'onglet Alertes (le contrôle doit y exister avant de disparaître de l'accueil).

### Mes alertes suivies
- **D-08:** Une « nouveauté » = un rappel suivi **non lu** (statut lu / non lu existant).
- **D-09:** **Carte à lignes** : une ligne par marque ou catégorie suivie avec son compteur, **3 lignes au maximum**, puis « Voir tout ».
- **D-10:** Sans aucun suivi : petite carte d'**invitation** (« Suivez vos marques ») avec un bouton vers la gestion des abonnements.
- **D-11:** Toucher une ligne ouvre la **liste des rappels de ce seul suivi**.

### Dernières alertes
- **D-12:** **Liste verticale** de cartes (vignette à gauche ; titre, marque et date à droite). Remplace le carrousel et son défilement automatique.
- **D-13:** **Retirer le bandeau** « X nouvelles alertes depuis votre dernière visite ».

### Claude's Discretion
- Nombre de cartes dans les dernières alertes (3 à 5).
- Choix des 3 suivis affichés quand il y en a plus (par exemple ceux qui ont le plus de non-lus) et destination de « Voir tout » (fil « Mes alertes » existant attendu).
- Maintien du badge « NOUVEAU », du bouton « Voir tous les rappels », du bouton de retour en haut.
- Hauteur de l'en-tête et animation de repli.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Projet
- `.planning/ROADMAP.md` : Phase 8, critères de succès
- `.planning/REQUIREMENTS.md` : HOME-01 à HOME-04
- `.planning/phases/07-syst-me-de-design/07-CONTEXT.md` : décisions du système de design

### Code existant
- `lib/screens/home_screen.dart` : accueil actuel
- `lib/screens/main_screen.dart` : onglets, badge de l'accueil, gate premier lancement hors ligne
- `lib/screens/alertes_screen.dart`, `lib/screens/mes_alertes_screen.dart` : abonnements et fil
- `lib/providers/mes_alertes_provider.dart`, `lib/providers/subscription_provider.dart` : données des suivis
- `lib/services/read_status_service.dart` : statut lu / non lu
- `lib/design/design.dart` : composants partagés

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `AppCard`, `AppButton`, `AppBadge`, `SectionHeader`, tokens `AppSpacing` / `AppRadius`.
- `mesAlertesProvider` : rappels filtrés par abonnements (base du comptage par suivi).
- `ReadStatusService` : `getUnreadCount`.
- `OfflineImage`, `SyncStatusBanner` : à conserver.

### Established Patterns
- Riverpod ; l'accueil charge d'abord la base locale puis l'API (mode hors ligne).
- Les statuts lus sont relus à la demande : les compteurs doivent se rafraîchir au retour d'une fiche détail.
- Garde globale anti-styles en dur (07-09).

### Integration Points
- `newAlertsNotifier` (badge de l'onglet Accueil) est alimenté par `HomeScreen` : à préserver.
- La bascule des notifications n'existe aujourd'hui que dans `home_screen.dart`.
- Tests à adapter : `test/home_offline_test.dart`, `test/home_screen_loading_test.dart`, `test/home_screen_states_test.dart`, `test/offline_first_launch_test.dart`.
- `flutter analyze` à 0 issue et tests verts en fin de phase.

</code_context>

<specifics>
## Specific Ideas

Résumé des suivis voulu sous cette forme :

```
Mes alertes suivies
+--------------------------+
| Danone           [2]  >  |
| Alimentation     [5]  >  |
| Bébé             [0]  >  |
|          Voir tout       |
+--------------------------+
```

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 8-Nouvel accueil*
*Context gathered: 2026-12-07*
