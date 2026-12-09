# Phase 9: Refonte des écrans - Context

**Gathered:** 2026-12-07
**Status:** Ready for planning
**Mode:** Autonome. L'utilisateur a demandé d'enchaîner sans intervention : les réponses ci-dessous sont les recommandations de Claude, non validées par l'utilisateur.

<domain>
## Phase Boundary

Tous les écrans au-delà de l'accueil adoptent le design des phases 7 et 8 (SCRN-01 à SCRN-04) : listes, filtres et recherche ; détail d'un rappel ; abonnements, Mes alertes, favoris ; scanner et résultat, À propos, contact, onboarding. Présentation uniquement : aucune nouvelle fonctionnalité métier, aucune nouvelle dépendance.

</domain>

<decisions>
## Implementation Decisions

### Listes, recherche et filtres
- **D-01:** Toutes les listes de rappels utilisent une seule carte de rappel partagée, visuellement alignée sur `LatestAlertCard` de l'accueil (vignette à gauche, titre, marque, date), avec le statut lu / non lu et le favori là où ils existent déjà.
- **D-02:** Filtres, tris et recherche gardent exactement leur comportement ; seuls l'habillage (puces `AppChip`, boutons `AppButton`, en-têtes `SectionHeader`) et les textes accentués changent.

### Détail d'un rappel
- **D-03:** Ordre : image, titre et marque, niveau de risque, que faire (conduite à tenir), produit et lots, dates, distributeurs, autres informations, puis actions existantes. Aucune information actuelle n'est supprimée.
- **D-04:** Le risque s'affiche avec `RiskBadge` (couleur, icône et libellé) ; le rouge reste réservé au risque grave et aux erreurs.

### Abonnements, Mes alertes, favoris
- **D-05:** Mêmes cartes, mêmes états vide / chargement / erreur / hors ligne que l'accueil ; aucune exception brute affichée.

### Scanner, À propos, contact, onboarding
- **D-06:** Restyle avec les composants partagés ; parcours, permissions et champs de formulaire inchangés.

### Correctifs reportés de la phase 8 (à inclure)
- **D-07:** Appliquer les correctifs prioritaires de `08-UI-REVIEW.md` : tirer-pour-actualiser inopérant sur la liste d'un suivi vide hors ligne ; repli de `SectionHeader` selon la place réellement nécessaire ; état de chargement du bouton « Rafraîchir » ; titre qui passe sous la barre d'état au repli ; texte indicatif de recherche tronqué à 360 dp.

### Claude's Discretion
Découpage des fichiers, regroupement des plans, détails de mise en page non couverts ci-dessus, dans le respect des tokens de `lib/design/`.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lib/design/design.dart` : `AppCard`, `AppButton`, `AppBadge`, `AppChip`, `RiskBadge`, `SectionHeader`, tokens.
- `lib/widgets/home/latest_alert_card.dart`, `lib/widgets/rappel_card.dart`, `shimmer_loading.dart`, `offline_empty_state.dart`, `sync_status_banner.dart`.

### Established Patterns
- Riverpod 3 ; garde `test/design/no_hardcoded_style_test.dart` ; `flutter analyze` à 0 issue ; 642 tests réussis au début de la phase.

### Integration Points
- Gros fichiers : `search_screen.dart` (864 lignes), `rappel_details_page.dart` (701), `rappel_screen.dart` (393), `filter_panel.dart` (332).

</code_context>

<specifics>
## Specific Ideas

No specific requirements — open to standard approaches.

</specifics>

<deferred>
## Deferred Ideas

- Correspondance des suivis insensible aux accents (`SubscriptionService.matchesSubscriptions`) : défaut fonctionnel hors périmètre design, à planifier avant publication.

</deferred>
