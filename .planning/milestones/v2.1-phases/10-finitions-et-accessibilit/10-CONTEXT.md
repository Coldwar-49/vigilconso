# Phase 10: Finitions et accessibilité - Context

**Gathered:** 2026-12-08
**Status:** Ready for planning
**Mode:** Autonome. D-01 à D-04 ont été choisies par l'utilisateur ; D-05 à D-08 sont des choix de Claude, non validés par l'utilisateur.

<domain>
## Phase Boundary

Finitions de la v2.1 (POLISH-01 à POLISH-04) : états homogènes, libellés et informations exacts, accessibilité, animations sobres. Présentation uniquement : aucune nouvelle fonctionnalité métier, aucune nouvelle dépendance.

</domain>

<decisions>
## Implementation Decisions

### À propos (choix de l'utilisateur)
- **D-01:** Version affichée : 2.1.0. `pubspec.yaml` passe aussi à 2.1.0 (numéro de build incrémenté, aujourd'hui `1.1.0+2`). Un test vérifie que l'écran et `pubspec.yaml` concordent.
- **D-02:** Description : « VigilConso vous informe des rappels de produits en France. Recherchez un produit, scannez son code-barres et suivez des marques ou des catégories pour être alerté. Données publiques RappelConso ; application non officielle. »
- **D-03:** Retirer la ligne « Site web : www.vigiconso.fr » et garder l'e-mail vigilconso@gmail.com.

### Animations (choix de l'utilisateur)
- **D-04:** Niveau sobre : fondus courts entre chargement, contenu et erreur, retour visuel sur le favori, transitions de page standard. Tout se coupe quand « réduire les animations » est activé. Aucune nouvelle dépendance.

### États et accessibilité (choix de Claude)
- **D-05:** Tous les écrans utilisent les composants d'état partagés (`StateMessage`, squelettes, `OfflineEmptyState`) ; aucune exception brute affichée.
- **D-06:** Cibles : contraste AA en clair et en sombre, zones tactiles d'au moins 48 dp, texte agrandi à 200 % sans débordement à 360 dp, libellés sémantiques sur les boutons à icône seule et les images.
- **D-07:** L'accueil n'affiche aucune version trouvée dans `lib/` : ne pas en ajouter. Le critère « même version sur l'accueil et À propos » se limite à vérifier qu'aucune version contradictoire n'est affichée.
- **D-08:** Corriger les libellés relevés dans `09-refonte-des-crans/deferred-items.md` (dont l'accord « 1 autres rappels »).

### Textes Material (choix de l'utilisateur)
- **D-09:** Traduire avec `flutter_localizations` (paquet du SDK Flutter). Seule exception à « aucune nouvelle dépendance » ; remplace le délégué maison prévu par défaut dans `10-UI-SPEC.md`.

### Consignes de la fiche (choix de l'utilisateur)
- **D-10:** Déplacée vers la phase 09.1 (D-03), qui s'exécute avant celle-ci. La phase 09.1 retire aussi les niveaux de risque et leur filtre : `10-UI-SPEC.md` doit être lu en tenant compte de ce changement.

### Claude's Discretion
Découpage des plans, durées d'animation et détails de mise en page, dans le respect des tokens de `lib/design/`.

</decisions>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lib/design/design.dart`, `lib/widgets/state_message.dart`, `content_width.dart`, `shimmer_loading.dart`, `offline_empty_state.dart`.

### Established Patterns
- Riverpod 3 ; garde `test/design/no_hardcoded_style_test.dart` ; `flutter analyze` à 0 issue.

### Integration Points
- `lib/screens/about_screen.dart` : version, description et contact en dur.

</code_context>

<specifics>
## Specific Ideas

Aucune au-delà des décisions ci-dessus.

</specifics>

<deferred>
## Deferred Ideas

- Correspondance des suivis insensible aux accents (`SubscriptionService.matchesSubscriptions`) : défaut fonctionnel, à planifier avant publication.

</deferred>
