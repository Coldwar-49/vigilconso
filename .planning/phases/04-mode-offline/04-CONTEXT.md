# Phase 4: Mode Offline - Context

**Gathered:** 2026-12-04
**Status:** Ready for planning

<domain>
## Phase Boundary

L'app reste utilisable sans connexion : base locale SQLite (`drift`) contenant les rappels des 30 derniers jours, synchronisation automatique (app ouverte, retour du réseau, arrière-plan), date de dernière synchro visible et état hors ligne signalé (OFFL-01 à OFFL-04).

</domain>

<decisions>
## Implementation Decisions

### Contenu hors ligne
- **D-01:** La première photo de chaque rappel des 30 derniers jours est disponible hors ligne (voir D-11 pour les conditions de téléchargement).
- **D-02:** Les favoris restent entièrement consultables hors ligne (texte et toutes les photos) tant qu'ils sont en favori, même au-delà de 30 jours.
- **D-03:** Les rappels de plus de 30 jours (hors favoris) et leurs photos sont purgés à chaque synchro.
- **D-04:** La synchro couvre toutes les catégories, pas seulement les catégories suivies.

### Écrans sans réseau
- **D-05:** La recherche et les filtres fonctionnent sur la base locale, avec une mention claire que les résultats sont limités aux 30 derniers jours.
- **D-06:** L'accueil (derniers rappels) et le Fil des alertes se remplissent depuis la base locale.
- **D-07:** Le scanner cherche dans la base locale. Rappel trouvé : il s'affiche. Non trouvé : « Vérification incomplète hors ligne ». **Ne jamais afficher « produit non rappelé » hors ligne** (sécurité : les rappels de plus de 30 jours manquent).
- **D-08:** Premier lancement sans réseau (base vide) : écran explicatif « Connectez-vous une première fois pour télécharger les rappels », bouton Réessayer, synchro automatique au retour du réseau.

### Synchronisation
- **D-09:** Synchro au lancement, au retour au premier plan, au retour du réseau, et en arrière-plan app fermée (Android surtout ; iOS décide du moment).
- **D-10:** Fréquence de la tâche de fond : toutes les 6 h.
- **D-11:** Le texte se synchronise sur tout réseau. En données mobiles, les vignettes ne sont pas préchargées : elles attendent le Wi-Fi ou leur premier affichage.
- **D-12:** « Tirer pour actualiser » force une synchro. La synchro de fond n'émet aucune notification (les alertes restent le push de la phase 3).

### Indicateurs
- **D-13:** Date de dernière synchro sur l'accueil, la liste des rappels, la recherche et le Fil des alertes (ligne discrète).
- **D-14:** Hors ligne : un bandeau unique, évolution de `CacheIndicator`, du type « Hors ligne · données du 4 déc. à 14:30 ». En ligne, seule la ligne discrète reste.
- **D-15:** Synchro en cours : petit indicateur « Synchronisation… » non bloquant, données locales utilisables. Échec app ouverte : message et « Réessayer », date précédente conservée.
- **D-16:** Date relative (« il y a 12 min », « il y a 3 h ») puis absolue (« le 2 déc. à 14:30 ») au-delà de 24 h.

### Décisions prises à la planification (2026-12-05, après recherche)
- **D-17:** Les 4 bugs existants relevés dans `04-RESEARCH.md` sont corrigés dans cette phase : recherche en ligne rejetée par l'API, scanner manquant un code-barres à zéro initial (sécurité), favoris à deux clés, champs perdus par `Rappel.toJson()`.
- **D-18:** En ligne, liste, recherche et Fil des alertes lisent le réseau d'abord (historique complet), la base locale en repli. L'accueil lit la base d'abord. Cette décision précise le « cache BDD prioritaire » de la roadmap.
- **D-19:** Les photos d'un favori sont téléchargées dès son ajout, même en données mobiles. Les favoris antérieurs sont rattrapés en Wi-Fi.

### Claude's Discretion
Aucune réponse « à vous de voir ». Les points suivants n'ont **pas été discutés** et reviennent à la recherche et au plan :
- Reprise des données existantes (favoris, abonnements, statut lu) : la recherche de phase 3 envisageait un transfert vers `drift` en phase 4. Aucune donnée utilisateur ne doit être perdue.
- Comportement sur web et Windows (la tâche de fond et la base locale n'y sont pas équivalentes).
- Choix des paquets (connectivité, tâche de fond, cache d'images) et schéma de la base.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Périmètre
- `.planning/ROADMAP.md` — Phase 4 : objectif, 4 critères de succès, 4 plans esquissés ; Phase 5 dépend de la synchro de cette phase
- `.planning/REQUIREMENTS.md` — OFFL-01 à OFFL-04
- `.planning/PROJECT.md` — contraintes projet

### Antécédents
- `.planning/phases/03-alertes-personnalisees/03-RESEARCH.md` — stockage des abonnements et migration envisagée vers `drift`
- `.planning/phases/03-alertes-personnalisees/03-UAT.md` — corrections de cache et d'actualisation ; un point mineur du Fil reste ouvert, test push bloqué
- `.planning/phases/02-refactoring-qualite/02-CONTEXT.md` — Riverpod et modèle `Rappel`

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `lib/widgets/cache_indicator.dart` — base du bandeau hors ligne (D-14)
- `lib/widgets/pull_to_refresh.dart` — geste de synchro manuelle (D-12)
- `cached_network_image` — déjà dans `pubspec.yaml` ; les écrans lus utilisent `Image.network`
- `ImageUtils.proxiedUrl()` — les photos passent par le proxy wsrv.nl

### Established Patterns
- `RappelService` : méthodes statiques, cache SharedPreferences par catégorie (5 min, repli sur cache ancien en cas d'erreur dans `fetchRappels`)
- `fetchLatestRappels` renvoie `[]` en cas d'erreur et `fetchSubscribedRappels` lève une exception : aucun repli local
- Écrans (accueil, recherche, favoris) manipulent des maps `dynamic`, pas seulement `Rappel`
- `FavoritesService` stocke la map complète du rappel dans SharedPreferences

### Integration Points
- `lib/services/rappel_service.dart` — couche offline-first
- `lib/providers/rappel_provider.dart` (`isFromCacheProvider`), `lib/providers/mes_alertes_provider.dart`
- `lib/screens/home_screen.dart`, `rappel_screen.dart`, `search_screen.dart`, `barcode_scanner.dart`, `favorites_screen.dart`, `rappel_details_page.dart`
- `lib/main.dart` — enregistrement de la tâche de fond et initialisation de la base

### Points à vérifier par la recherche
- Le scanner interroge un **autre dataset** (`rappelconso-v2-gtin-trie`, champ `gtin`) que les listes (`rappelconso-v2-gtin-espaces`) : vérifier que la synchro peut obtenir les codes-barres nécessaires à D-07.
- `Rappel.fromJson`/`toJson` ne gardent ni le GTIN ni `sous_categorie_produit` (affiché sur la fiche) : le schéma local doit conserver tous les champs utilisés.
- `fetchRappels` est limité à 100 enregistrements par appel : la synchro des 30 jours doit paginer.

</code_context>

<specifics>
## Specific Ideas

- Libellés proposés et retenus : « Vérification incomplète hors ligne », « Hors ligne · données du 4 déc. à 14:30 », « Connectez-vous une première fois pour télécharger les rappels ».
- Tension à garder en tête : la phase 5 prévoit une mise à jour horaire du widget, alors que la synchro de fond est à 6 h (D-10). À trancher en phase 5.

</specifics>

<deferred>
## Deferred Ideas

- Notification locale après synchro de fond pour les nouveaux rappels suivis — écartée en phase 4.

</deferred>

---

*Phase: 04-mode-offline*
*Context gathered: 2026-12-04*
