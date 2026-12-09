# Phase 8 : Nouvel accueil - Research

**Researched:** 2026-12-07
**Domain:** Flutter (Material 3), Riverpod 3, refonte d'un écran existant
**Confidence:** HIGH (recherche dans le code et les sources des paquets installés)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

#### En-tête, recherche et scan
- **D-01:** Garder l'en-tête en dégradé avec le nom et le slogan, en version **compacte**. **Retirer le badge « v1.1.0 »** (la version reste dans À propos).
- **D-02:** La **barre de recherche reste fixée en haut** au défilement ; l'en-tête se replie.
- **D-03:** Le scan est une **icône au bout de la barre de recherche**. Le bouton « Scanner un produit » sous la barre disparaît.

#### Ordre et contenu de la page
- **D-04:** Ordre sous la recherche : 1) Mes alertes suivies, 2) Dernières alertes, puis les catégories et, le cas échéant, la carte de notifications.
- **D-05:** Catégories : **rangée compacte** d'icônes défilantes ; le bouton pleine largeur « Toutes les catégories » devient un lien discret.
- **D-06:** **Supprimer la grille « Fonctionnalités »**.
- **D-07:** Carte « Alertes instantanées » visible **seulement tant que les notifications sont désactivées**. La désactivation passe dans l'onglet Alertes (le contrôle doit y exister avant de disparaître de l'accueil).

#### Mes alertes suivies
- **D-08:** Une « nouveauté » = un rappel suivi **non lu** (statut lu / non lu existant).
- **D-09:** **Carte à lignes** : une ligne par marque ou catégorie suivie avec son compteur, **3 lignes au maximum**, puis « Voir tout ».
- **D-10:** Sans aucun suivi : petite carte d'**invitation** (« Suivez vos marques ») avec un bouton vers la gestion des abonnements.
- **D-11:** Toucher une ligne ouvre la **liste des rappels de ce seul suivi**.

#### Dernières alertes
- **D-12:** **Liste verticale** de cartes (vignette à gauche ; titre, marque et date à droite). Remplace le carrousel et son défilement automatique.
- **D-13:** **Retirer le bandeau** « X nouvelles alertes depuis votre dernière visite ».

### Claude's Discretion
- Nombre de cartes dans les dernières alertes (3 à 5).
- Choix des 3 suivis affichés quand il y en a plus (par exemple ceux qui ont le plus de non-lus) et destination de « Voir tout » (fil « Mes alertes » existant attendu).
- Maintien du badge « NOUVEAU », du bouton « Voir tous les rappels », du bouton de retour en haut.
- Hauteur de l'en-tête et animation de repli.

### Deferred Ideas (OUT OF SCOPE)
None — discussion stayed within phase scope

*(Frontière de phase : la refonte des autres écrans est la phase 9 ; états homogènes, accessibilité AA et animations sont la phase 10.)*
</user_constraints>

Le contrat `08-UI-SPEC.md` (approuvé) a tranché les points de discrétion : 5 cartes, tri des suivis par non-lus décroissants, « Voir tout » vers Alertes / Fil, en-tête 140 / 64, badge « NOUVEAU », « Voir tous les rappels » et retour en haut conservés. Le planner doit le suivre.

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| HOME-01 | Barre de recherche mise en avant en haut, recherche en un geste | Pattern 1 (`SliverPersistentHeader` épinglé), `SearchScreen(initialQuery:)` existant |
| HOME-02 | Dernières alertes en cartes soignées dès l'ouverture | Chargement « base locale puis API » existant à conserver ; pièges 7 et 8 |
| HOME-03 | Scan depuis l'accueil sans passer par un autre onglet | `Navigator.push(BarcodeScannerPage())` déjà en place, déplacé en suffixe du champ |
| HOME-04 | Résumé « Mes alertes suivies » avec nouveautés par marque ou catégorie | Patterns 2, 3, 4 ; pièges 1 à 6 |
</phase_requirements>

## Summary

La phase est presque entièrement une réorganisation de `lib/screens/home_screen.dart` (696 lignes) avec les composants de la phase 7. Aucune dépendance n'est à ajouter. La seule partie réellement nouvelle est le résumé des suivis, qui demande des données qui n'existent pas aujourd'hui : un résultat **par suivi** et un statut de lecture **observable**. [VERIFIED: codebase]

Trois mécanismes partagés manquent et doivent être construits avant l'écran : (1) un provider par suivi (`FutureProvider.autoDispose.family`) qui réutilise `RappelService.fetchSubscribedRappels` avec un seul élément ; (2) un signal de changement des lus dans `ReadStatusService` ; (3) un état de navigation partagé (onglet + sous-onglet) lu par `MainScreen` et `AlertesScreen`. S'y ajoute un état partagé des notifications pour D-07. [VERIFIED: codebase]

État de départ mesuré le 2026-12-07 : `flutter test` donne **533 tests réussis, 4 ignorés** (et non 403 comme l'indiquent REQUIREMENTS.md et STATE.md) ; `flutter analyze` donne 0 issue. [VERIFIED: exécution locale]

**Primary recommendation:** construire d'abord les trois mécanismes partagés et le contrôle des notifications dans Alertes, puis les blocs de l'accueil dans des fichiers séparés (`lib/widgets/home/`), et assembler `HomeScreen` en dernier avec l'adaptation des tests.

## Project Constraints

Aucun `CLAUDE.md` ni dossier de skills dans le projet. [VERIFIED: filesystem] Contraintes qui en tiennent lieu :
- Documents et échanges en français (préférence utilisateur).
- `flutter analyze` à 0 issue et tests verts en fin de phase.
- v2.1 : design et présentation uniquement, pas de nouvelle logique métier ; Flutter + Riverpod conservés.
- Garde `test/design/no_hardcoded_style_test.dart` sur `lib/screens` et `lib/widgets` (récursif) : pas de `fontSize`, couleur, `EdgeInsets`, rayon ou `spacing` littéral ; pas de `Card(`, `FilledButton(`, `OutlinedButton(`, `ElevatedButton(`, `*Chip(` bruts. `SwitchListTile`, `TextButton`, `IconButton` sont permis. [VERIFIED: test/helpers/style_scan.dart]

## Architectural Responsibility Map

Application mobile sans backend propre : les tiers sont adaptés.

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| En-tête, recherche, scan, catégories | UI (écran/widgets) | — | Navigation pure |
| Résultats par suivi | Provider Riverpod | `RappelService` / `LocalRappelStore` | Partagé entre accueil et liste d'un suivi |
| Statut lu / non lu | `ReadStatusService` | Provider Riverpod | La source reste SharedPreferences |
| Bascule d'onglet | Provider de navigation | `MainScreen`, `AlertesScreen` | Les écrans ne se connaissent pas |
| Notifications activées | Provider Riverpod | `NotificationService` (OneSignal) | Deux écrans montés en même temps |
| Dernières alertes | `HomeScreen` (existant) | drift puis API | Comportement inchangé |

## Standard Stack

Rien à installer. [VERIFIED: pubspec.yaml, .dart_tool/package_config.json]

| Brique | Version | Usage |
|--------|---------|-------|
| Flutter / Dart | 3.47.6 / 3.13.5 | `CustomScrollView`, `SliverPersistentHeader` |
| flutter_riverpod | 3.4.3 résolu | Providers |
| shared_preferences | existant | Lus, abonnements |
| onesignal_flutter | 5.4.1 résolu | Notifications |
| `lib/design/design.dart` | phase 7 | `AppCard`, `AppButton`, `AppBadge`, `SectionHeader`, tokens |

## Architecture Patterns

### Diagramme

```
SubscriptionService (prefs) --> subscriptionProvider
                                     |
                                     v  un élément par suivi
     followRappelsProvider(suivi) --> fetchSubscribedRappels --> API
                                     |                       \-> drift (repli, fromLocal=true)
ReadStatusService.markAsRead         |
     --> signal revision --> readIdsProvider
                                     |
                      +--------------+--------------+
                      v                             v
          Carte « Mes alertes suivies »     Page d'un seul suivi
                      |
          « Voir tout » / « Choisir mes marques »
                      v
          navigationProvider --> MainScreen (onglet 3) + AlertesScreen (Fil | Abonnements)

drift latest(5) --(vide)--> API --> Dernières alertes --> newAlertsNotifier --> badge Accueil

NotificationService <-- notificationsProvider --> carte accueil (si désactivées)
                                             \-> SwitchListTile (Alertes / Abonnements)
```

### Structure recommandée

```
lib/
├── providers/
│   ├── follow_summary_provider.dart   # famille par suivi + résumé trié
│   ├── read_status_provider.dart
│   ├── navigation_provider.dart
│   └── notifications_provider.dart
├── screens/
│   ├── home_screen.dart               # assemblage + chargement des dernières alertes
│   └── follow_rappels_screen.dart     # D-11
└── widgets/home/
    ├── home_header_delegate.dart
    ├── follow_summary_section.dart
    ├── latest_alert_card.dart
    ├── categories_row.dart
    └── notifications_card.dart
```

`_AlertCardShimmer` doit rester une classe de ce nom (le test compare `runtimeType.toString()`). Une classe privée doit donc rester dans le fichier qui l'utilise : `home_screen.dart`, ou le fichier du bloc « Dernières alertes ».

### Découpage suggéré

| Vague | Contenu |
|-------|---------|
| 1 | Lus observables + providers par suivi (tests unitaires) ; navigation partagée ; notifications partagées + interrupteur dans Alertes. Les deux derniers modifient `alertes_screen.dart` : les mettre dans le même plan ou en série |
| 2 | Page d'un suivi ; blocs `widgets/home/` ; repli de `SectionHeader` |
| 3 | Assemblage `HomeScreen`, suppression de l'ancien code, adaptation des 3 tests d'accueil |

### Pattern 1 : en-tête repliable épinglé

Un seul `SliverPersistentHeader(pinned: true)` avec un délégué maison ; supprimer l'`AppBar` et `extendBodyBehindAppBar`.

- `minExtent` et `maxExtent` incluent `MediaQuery.paddingOf(context).top` et les hauteurs mises à l'échelle par `MediaQuery.textScalerOf`. Passer ces valeurs au constructeur et les comparer dans `shouldRebuild`, avec le texte et le contrôleur.
- La structure de l'arbre ne doit pas dépendre de `shrinkOffset` (pas de `if` qui retire le titre) : sinon le `TextField` peut perdre le focus. Utiliser `Positioned` + `Opacity` + `IgnorePointer` + `ExcludeSemantics`.
- Barre d'état : `AnnotatedRegion<SystemUiOverlayStyle>` (`light` en thème clair, `dark` en thème sombre).
- `AppMenu` n'est plus dans une `AppBar` : lui ajouter un paramètre de couleur et le transmettre à `PopupMenuButton.iconColor` (`onPrimary`).
- Envelopper le défilement dans `PullToRefresh` (existant, gère aussi la souris) et régler au besoin `edgeOffset` si l'indicateur gêne l'en-tête.
- Largeur maximale 640 : `Center` + `ConstrainedBox` dans chaque `SliverToBoxAdapter`.

### Pattern 2 : un provider par suivi

```dart
typedef Follow = ({bool isBrand, String value}); // égalité par valeur

final followRappelsProvider = FutureProvider.autoDispose
    .family<({List<Rappel> rappels, bool fromLocal}), Follow>(
  (ref, f) async {
    var fromLocal = false;
    final brands = f.isBrand ? [f.value] : const <String>[];
    final categories = f.isBrand ? const <String>[] : [f.value];
    final raw = await RappelService.fetchSubscribedRappels(
      brands: brands,
      categories: categories,
      local: ref.read(localRappelStoreProvider),
      onSource: (v) => fromLocal = v, // ne pas toucher filFromLocalProvider
    );
    final rappels = raw
        .map(Rappel.fromJson)
        .where((r) => SubscriptionService.matchesSubscriptions(
            r.marqueProduit, r.categorieProduit ?? '', brands, categories))
        .toList(); // même filtre que le Fil (voir Open Question 1)
    return (rappels: rappels, fromLocal: fromLocal);
  },
  retry: (_, __) => null,
);
```

- `retry` désactivé : Riverpod 3 réessaie par défaut jusqu'à 10 fois toute `Exception`, avec des délais de 200 ms à 6,4 s. [VERIFIED: riverpod-3.4.3 `ProviderContainer.defaultRetry`] Sans cela, hors ligne et base vide, chaque suivi relance des requêtes et l'état « indisponible » est instable.
- Le tri « plus de non-lus » impose d'interroger **tous** les suivis, pas seulement 3. Tant que tous ne sont pas résolus, garder l'ordre marques puis catégories ; trier ensuite, les comptes inconnus en dernier.
- Rechargement : `ref.listen(syncSuccessTickProvider, ...)` puis `ref.invalidate(followRappelsProvider)`, et invalidation explicite dans le tirer-pour-actualiser. Préférer `syncSuccessTickProvider` à `lastSuccessAt` : ce dernier change aussi au démarrage (lecture de la base) et provoquerait une double requête.
- L'ajout ou le retrait d'un suivi est couvert si le résumé fait `ref.watch(subscriptionProvider)`.
- La page d'un suivi observe **le même provider** : le compteur et le nombre de « NON LU » sont égaux par construction.

### Pattern 3 : statut de lecture observable

Les lus sont aujourd'hui relus à la demande ; `RappelDetailsPage` les écrit dans `initState` sans notifier personne. [VERIFIED: codebase] Un signal à la source couvre tous les cas du contrat (retour d'une fiche, lecture depuis Favoris, Fil, recherche ou widget) sans détecter les retours d'écran.

```dart
// ReadStatusService
static final ValueNotifier<int> revision = ValueNotifier(0);
// à la fin de markAsRead, après setStringList : revision.value++;

final readIdsProvider = FutureProvider<Set<String>>((ref) {
  void onChange() => ref.invalidateSelf();
  ReadStatusService.revision.addListener(onChange);
  ref.onDispose(() => ReadStatusService.revision.removeListener(onChange));
  return ReadStatusService.getReadIds();
}, retry: (_, __) => null);
```

Faire aussi observer ce provider par `MesAlertesScreen`, qui ne lit les lus que dans `initState` : sinon un rappel lu depuis l'accueil reste « NON LU » dans le Fil ouvert par « Voir tout ».

### Pattern 4 : navigation vers un onglet et un sous-onglet

- `NotifierProvider` contenant `(tab, alertesSubTab, sequence)` ; la séquence permet de redemander la même destination.
- `MainScreen` remplace `_currentIndex` par ce provider ; conserver `newAlertsNotifier.value = 0` quand l'onglet 0 est choisi.
- `AlertesScreen` remplace `DefaultTabController` par un `TabController` détenu par l'état et fait `ref.listen` sur la demande. Il est toujours monté dans l'`IndexedStack`.
- Préférer un provider à un `ValueNotifier` global : il est remis à zéro à chaque `ProviderScope` de test. `HomeScreen` monté seul fonctionne sans autre câblage.

### Pattern 5 : état partagé des notifications

- Provider injectable enveloppant `NotificationService` (méthodes statiques, impossibles à simuler directement ; sur l'hôte de test `isSubscribed` et `subscribe` renvoient toujours `false`).
- État `(enabled, busy)` ; `toggle` renvoie le succès pour que l'appelant affiche le bon message. En cas d'exception, conserver la valeur précédente.
- `optedIn` vaut `false` sans permission système. [VERIFIED: onesignal_flutter-5.4.1 `pushsubscription.dart`] Il est chargé de façon asynchrone à l'initialisation (`bool?`) : s'abonner à `OneSignal.User.pushSubscription.addObserver` dans l'implémentation mobile évite que la carte reste affichée à tort, ou que l'état soit périmé après un changement dans les réglages.
- `NotificationService` a deux implémentations (`_mobile`, `_web`) : toute méthode ajoutée doit exister dans les deux.

### Anti-patterns à éviter
- Calculer les compteurs à partir de `mesAlertesProvider` : plafond de 100 tous suivis confondus, faux 0 possibles.
- Écrire dans `filFromLocalProvider` depuis les requêtes de l'accueil : il pilote le bandeau hors ligne.
- Mettre toute la page dans un `SliverToBoxAdapter(Column)` unique avec l'en-tête dedans : l'en-tête doit être son propre sliver.
- Attendre les suivis avant d'afficher les dernières alertes.

## Don't Hand-Roll

| Problème | Ne pas construire | Utiliser | Pourquoi |
|----------|-------------------|----------|----------|
| Requête par suivi et repli hors ligne | Nouvelle URL API | `fetchSubscribedRappels` | Échappement, `order_by`, repli drift déjà gérés |
| Image avec cache | `Image.network` | `OfflineImage` (URL brute) | Mode hors ligne |
| Carte de la liste d'un suivi | Nouvelle carte | `RappelCard`, `RappelCardShimmer` | Phase 9 les refondra |
| Mentions hors ligne | Nouveaux textes | `SyncStatusBanner`, `OfflineLimitNotice`, `kOfflineLimitText`, `OfflineEmptyState` | Formulations de sécurité validées |
| Date | Parsing maison | `RappelService.parseDate` | Deux formats |
| Pull-to-refresh | `RefreshIndicator` reconfiguré | `PullToRefresh` | Souris desktop/web |

## Common Pitfalls

### Piège 1 : identifiant de lecture différent selon la représentation
`getRappelId` prend `reference_fiche ?? libelle ?? numero_fiche` ; `reference_fiche` n'existe pas en v2, la clé est donc le libellé. `Rappel.toJson()` remplace un libellé absent par `modeles_ou_references`. Une carte brute et une carte typée peuvent donc donner deux identifiants. [VERIFIED: codebase]
**Éviter :** compter, afficher et ouvrir la fiche avec le même `rappel.toJson()`, y compris dans les dernières alertes (`Rappel.fromJson(m).toJson()`). Ne pas changer la clé (données déjà stockées).

### Piège 2 : faux zéro
Compte inconnu (erreur, chargement) affiché comme 0.
**Éviter :** distinguer les trois états à partir de l'`AsyncValue` ; « — » en erreur sans valeur ; mention des 30 jours si `fromLocal`.

### Piège 3 : recherche de marque côté serveur et filtre côté app divergents
`search(marque_produit,"nestle")` et `"nestlé"` renvoient le même résultat (insensible aux accents). [VERIFIED: API data.economie.gouv.fr, 2026-12-07] `matchesSubscriptions` fait un `contains` sensible aux accents : un suivi « Nestle » sans accent est filtré à 0 dans le Fil. En sens inverse, hors ligne le `contains` accepte des sous-chaînes que la recherche serveur (par mots) ne trouve pas. Voir Open Question 1.

### Piège 4 : abonnements en cours de lecture
Afficher l'invitation pendant le chargement. **Éviter :** invitation seulement si `hasValue && subs.isEmpty`.

### Piège 5 : rechargements qui font clignoter
Après `invalidate`, Riverpod conserve la valeur précédente. Tester `hasValue` avant `isLoading` pour garder les anciens compteurs pendant l'actualisation.

### Piège 6 : onglets cachés
Dans Flutter 3.47, `IndexedStack` n'introduit pas de `TickerMode` : les onglets cachés ne sont pas mis en pause. En revanche, une page empilée met en pause les abonnements Riverpod de l'écran couvert (flutter_riverpod 3.4.3 suit `TickerMode`) ; ils reprennent au retour. [VERIFIED: sources SDK et paquet] Un test qui attend une mise à jour pendant qu'une page couvre l'accueil échouera : vérifier après `pop`.

### Piège 7 : vignette 80 x 80
Le substitut par défaut d'`OfflineImage` contient le texte « Image indisponible », qui déborde à grande taille de police. **Éviter :** passer un `errorBuilder` avec icône seule et `semanticLabel`.

### Piège 8 : débordements à 200 % et 320 px
`SectionHeader` place `trailing` hors `Expanded`. **Éviter :** repli dans `SectionHeader` (action sous le titre selon largeur et `textScaler`), sans changer le rendu normal. La rangée de catégories ne doit pas être un `SizedBox` de hauteur fixe : `SingleChildScrollView(horizontal)` + `Row`.

### Piège 9 : tests et slivers
Les finders ignorent par défaut ce qui est hors de la zone visible. Avec les suivis placés avant les alertes, un test en 800 x 600 peut ne plus trouver un libellé. Utiliser une vue haute (800 x 1600) ou `scrollUntilVisible`.

### Piège 10 : icônes de catégorie
`AppConstants.categoryIcons` contient des **noms** (`String`), pas des `IconData`. Prévoir une table `clé -> IconData` (les valeurs existent dans `categories_screen.dart`, à ne pas refactorer au-delà du besoin).

### Piège 11 : lecteur d'écran
`AppCard(semanticLabel:)` ajoute un libellé sans exclure les enfants (double lecture). Pour les lignes de suivi : `Semantics(label:, button: true, onTap:, excludeSemantics: true)`.

### Piège 12 : séparateurs et marges
`dividerTheme.space` vaut 16 et `cardTheme.margin` n'est pas nul : `Divider(height: 1)` et `margin: EdgeInsets.zero`.

## Code Examples

### Tests existants à adapter

| Test | Changement |
|------|------------|
| `home_offline_test.dart` « compteur conservé » | Remplacer les attentes « 2 nouvelles alertes » par le rechargement des cartes ou `newAlertsNotifier.value == 2` |
| `home_offline_test.dart` « pull-to-refresh » | `find.byType(CustomScrollView).first` |
| `home_screen_states_test.dart` « error » | Après suppression de `last_seen_alert_date`, provoquer l'erreur avec `SharedPreferences.setMockInitialValues({'read_rappels': 12345})` : `getUnreadCount` lève dans le `try` de `_loadLatestRappels` (à vérifier à l'exécution) |
| `home_screen_states_test.dart` `_drain` | Commentaire sur le carrousel à mettre à jour |
| `home_screen_loading_test.dart` | A priori inchangé ; ajouter 320 px et échelle 2.0 |
| `offline_first_launch_test.dart` | A priori inchangé ; à relancer après la modification de `MainScreen` et `AlertesScreen` |
| `alertes_screen_test.dart`, `list_fil_status_test.dart` | À relancer (nouvel interrupteur, `TabController`) |

### Code à supprimer de `home_screen.dart`
`_imageAspect`, `_cardFraction`, `Timer`, `PageController`, `_startAutoScroll`, `_countNewAlerts`, `_saveLastSeenDate`, `_sessionLastSeen*`, `_newAlertsCount`, `_buildFeatureGrid`, bascule locale des notifications. La clé `last_seen_alert_date` n'est utilisée nulle part ailleurs ; la valeur restée sur les appareils est sans effet. [VERIFIED: grep]

## State of the Art

| Ancien | Actuel | Impact |
|--------|--------|--------|
| Riverpod 2 sans réessai | Riverpod 3 : réessai automatique et pause des abonnements hors écran | `retry:` explicite ; pièges 5 et 6 |

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | L'observateur OneSignal suffit à resynchroniser l'état après un changement dans les réglages système | Pattern 5 | Carte ou interrupteur périmés ; à valider sur appareil |
| A2 | La structure d'arbre stable suffit à conserver le focus du champ pendant le repli | Pattern 1 | Clavier qui se ferme ; à couvrir par un test |
| A3 | Quelques requêtes parallèles (une par suivi) sont acceptables pour l'API publique | Pattern 2 | Erreurs de quota avec beaucoup de suivis ; limite non vérifiée |

## Open Questions (RESOLVED)

1. **Filtre des résultats d'un suivi de marque saisi sans accent** — RESOLVED
   - Connu : le serveur trouve « nestlé » pour « nestle », le Fil le filtre ensuite (comportement existant).
   - Incertain : faut-il corriger dans cette phase.
   - Recommandation : appliquer le même filtre que le Fil (cohérence avec « Voir tout » et le filtre des notifications), et signaler le défaut à l'utilisateur comme correctif séparé (normaliser les accents dans `matchesSubscriptions`, qui touche aussi les notifications). Tant qu'il n'est pas corrigé, un 0 trompeur reste possible pour ces saisies.
   - **Décision :** même filtre sensible aux accents que le Fil (08-01) ; `matchesSubscriptions` non modifié en phase 8. Défaut déjà signalé à l'utilisateur ; 08-08 le consigne dans son SUMMARY comme correctif à planifier.

2. **Grosses catégories** — RESOLVED
   - Connu : « alimentation » compte 4421 rappels depuis le 2025-01-01 [VERIFIED: API] ; la requête est plafonnée à 100. Un nouvel abonné verra « 99+ », et après lecture le compteur reste le nombre de non-lus parmi les 100 plus récents.
   - Recommandation : conforme au contrat (même source que la liste) ; ne rien ajouter.
   - **Décision :** rien d'ajouté ; « 99+ » au-delà de 99 (08-06), compteur = non-lus parmi les 100 plus récents du suivi, identique à la liste ouverte.

3. **Erreur de lecture des abonnements** (stockage corrompu) — RESOLVED
   - Non prévu par l'UI-SPEC.
   - Recommandation : carte avec « Compteurs indisponibles. Tirez vers le bas pour réessayer. », jamais l'invitation.
   - **Décision :** appliquée dans 08-06 (`AsyncError` → carte « Compteurs indisponibles… ») ; réessai désactivé sur `subscriptionProvider` (08-05) pour que l'erreur soit visible.

4. **Scan en un ou deux gestes** — RESOLVED
   - `BarcodeScannerPage` s'ouvre sur un écran qui demande encore d'appuyer pour lancer la caméra. Le contrat demande seulement d'ouvrir cette page ; ne pas modifier le scanner (phase 9).
   - **Décision :** l'icône de l'accueil ouvre `BarcodeScannerPage` par `Navigator.push` (08-03, 08-07) ; scanner inchangé, sa refonte reste en phase 9.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Flutter SDK | Tout | oui | 3.47.6 | — |
| Appareil Android avec OneSignal configuré | Validation réelle des notifications | non vérifié | — | Tests avec provider simulé ; contrôle manuel reporté (DEVC-01) |

**Missing dependencies with no fallback:** aucune.

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | `flutter_test` (SDK), `http/testing`, drift en mémoire |
| Config file | aucun ; helpers dans `test/helpers/` |
| Quick run command | `flutter test test/home_offline_test.dart test/home_screen_states_test.dart test/home_screen_loading_test.dart test/design` |
| Full suite command | `flutter test && flutter analyze` (suite d'environ 90 s) |

### Phase Requirements → Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| HOME-01 | Champ visible après défilement ; soumission ouvre `SearchScreen` et vide le champ ; saisie blanche ignorée | widget | `flutter test test/home_header_test.dart` | non, Wave 0 |
| HOME-02 | 5 cartes max, ordre, « NOUVEAU », sans image, erreur isolée dans le bloc, badge d'onglet | widget | `flutter test test/home_screen_states_test.dart test/home_offline_test.dart` | oui, à adapter |
| HOME-03 | Icône avec infobulle ouvre `BarcodeScannerPage` (mocks de canaux d'`offline_first_launch_test.dart`) | widget | `flutter test test/home_header_test.dart` | non, Wave 0 |
| HOME-04 | Une requête par suivi ; pas d'éviction d'une marque par une catégorie ; erreur sans réessai ; `fromLocal` ; `filFromLocalProvider` inchangé | unit | `flutter test test/follow_summary_provider_test.dart` | non, Wave 0 |
| HOME-04 | 3 lignes triées, 99+, invitation, squelette, « — » ; compteur égal aux « NON LU » de la liste ; mise à jour après lecture | widget | `flutter test test/home_follow_summary_test.dart` | non, Wave 0 |
| HOME-04 | « Voir tout » et « Choisir mes marques » ouvrent le bon sous-onglet | widget (`MainScreen`) | `flutter test test/home_navigation_test.dart` | non, Wave 0 |
| D-07 | Carte masquée si activées ; interrupteur dans Alertes ; état partagé ; refus et échec | widget | `flutter test test/notifications_toggle_test.dart` | non, Wave 0 |
| Contrat UI | 320 px, texte à 200 %, thème sombre, sans débordement | widget | `flutter test test/home_screen_loading_test.dart` | oui, à étendre |

### Sampling Rate
- **Per task commit:** test ciblé + `flutter analyze`
- **Per wave merge:** `flutter test`
- **Phase gate:** suite complète verte et analyse à 0 issue avant `/gsd-verify-work`

### Wave 0 Gaps
- [ ] Les cinq nouveaux fichiers de test ci-dessus
- [ ] `test/helpers/` : faux provider de notifications et amorçage des abonnements (`subscription_brands` / `subscription_categories` : chaînes JSON ; `read_rappels` : liste de chaînes)

Manuel (appareil) : permission et désactivation réelles des notifications, icônes de la barre d'état, fluidité du repli, clavier.

## Security Domain

### Applicable ASVS Categories
| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | non | Aucun compte |
| V3 Session Management | non | — |
| V4 Access Control | non | — |
| V5 Input Validation | oui | Marque assainie par `fetchSubscribedRappels` et tronquée par `addBrand` ; recherche nettoyée par `fetchRappels` ; filtrage local en Dart |
| V6 Cryptography | non | — |

### Known Threat Patterns
| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Injection dans la clause `where` ODSQL | Tampering | Réutiliser les fonctions existantes, ne construire aucune URL |
| Exception brute affichée | Information disclosure | Textes du contrat, jamais `$e` |
| Absence de rappel affirmée à tort (sécurité des personnes) | Intégrité de l'information | Pièges 2 et 3 |

## Sources

### Primary (HIGH confidence)
- Code : écrans, providers, services, `lib/design/`, tests listés
- Sources installées : riverpod 3.4.3, flutter_riverpod 3.4.3, onesignal_flutter 5.4.1, Flutter 3.47.6 (`indexed_stack.dart`, `popup_menu.dart`)
- API publique RappelConso (requêtes de vérification du 2026-12-07)
- `flutter test` et `flutter analyze` exécutés le 2026-12-07

## Metadata

**Confidence breakdown:**
- Standard stack : HIGH, aucune nouveauté
- Architecture : HIGH pour les données et la navigation ; MEDIUM pour l'en-tête (non prototypé)
- Pitfalls : HIGH, sauf le débordement de `SectionHeader` (estimé, non mesuré)

**Research date:** 2026-12-07
**Valid until:** 2027-01-06
