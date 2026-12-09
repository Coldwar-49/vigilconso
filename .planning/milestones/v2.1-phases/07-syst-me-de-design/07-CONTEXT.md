# Phase 7: Système de design - Context

**Gathered:** 2026-12-06
**Status:** Ready for planning

<domain>
## Phase Boundary

Livrer le système de design partagé de l'app : thème clair et thème sombre, couleurs de risque, échelle typographique, grille d'espacements et composants réutilisables (cartes, boutons, puces, badges de risque, en-têtes). Les écrans existants adoptent ces composants là où ils remplacent un équivalent. La refonte de l'accueil est la phase 8, celle des autres écrans la phase 9, les finitions (états homogènes, accessibilité AA, animations) la phase 10.

</domain>

<decisions>
## Implementation Decisions

### Palette
- **D-01:** Identité claire et rassurante : blanc, **bleu profond** comme couleur de marque (remplace la graine rouge actuelle `0xFFCC1421` dans `lib/main.dart`), accents verts.
- **D-02:** Le **rouge est réservé au risque grave** (et aux erreurs système). Le vert sert aux confirmations et succès. Le bleu porte la marque et les actions principales.

### Couleurs de risque
- **D-03:** Niveaux **rouge (grave) / orange (modéré) / vert (faible)**, centralisés en un seul endroit et identiques sur tous les écrans.
- **D-04:** Chaque niveau a **aussi une icône et un libellé**, jamais la couleur seule (lisible pour les daltoniens).

### Typographie
- **D-05:** **Police embarquée dans l'app** (assets, ex. Inter), pas de téléchargement à l'exécution, pour fonctionner hors ligne (mode offline de la v2.0).
- **D-06:** Une échelle typographique unique et une grille d'espacements unique, appliquées via le thème (pas de tailles codées en dur dans les écrans).

### Forme et mode sombre
- **D-07:** **Cartes douces** : coins très arrondis, ombre légère.
- **D-08:** Thème sombre **bleu nuit**, même identité que le clair, textes et boutons lisibles.

### Claude's Discretion
- Teintes exactes du bleu, du vert, de l'orange et du rouge, tant que les contrastes restent lisibles (cible AA, vérifiée en phase 10).
- Choix de la police embarquée précise et de son licensing (police libre).
- Valeurs exactes de l'échelle d'espacements et des rayons.
- Organisation des fichiers du système de design (thème, tokens, widgets) dans `lib/`.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Projet
- `.planning/PROJECT.md` : objectif du jalon v2.1 et contraintes
- `.planning/REQUIREMENTS.md` : DSGN-01 à DSGN-04
- `.planning/ROADMAP.md` : Phase 7, critères de succès

### Code existant
- `lib/main.dart` : thèmes clair et sombre actuels (`_brandRed`, `cardTheme`, `navigationBarTheme`, `themeMode: ThemeMode.system`)
- `lib/widgets/rappel_card.dart` : seul composant de carte partagé (utilise `dynamic`)
- `lib/widgets/shimmer_loading.dart`, `lib/widgets/offline_empty_state.dart` : états existants (harmonisés en phase 10)
- `.planning/codebase/CONVENTIONS.md`, `.planning/codebase/STRUCTURE.md` : conventions et structure

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `ThemeData` / `ColorScheme.fromSeed` dans `main.dart` : point d'entrée pour changer la couleur de marque et les thèmes.
- `RappelCard` : à faire évoluer vers le composant carte partagé.
- `shimmer_loading.dart`, `offline_empty_state.dart`, `sync_status_banner.dart` : composants déjà partagés.

### Established Patterns
- Material 3 (`useMaterial3: true`), `ThemeMode.system`, Riverpod pour l'état.
- Environ 24 couleurs `Colors.red / orange / green / amber` codées en dur dans les écrans, et 10 `Color(0x…)` (dont `main.dart`, `onboarding_screen.dart`, `search_screen.dart`, `rappel_card.dart`) : à remplacer par des couleurs du thème.

### Integration Points
- Les tests existants (403) et `flutter analyze` à 0 issue doivent rester verts : le changement de thème ne doit pas casser les tests widget (par ex. ceux qui cherchent des types ou des couleurs).

</code_context>

<specifics>
## Specific Ideas

Style « rassurant et clair » : blanc, bleu profond, accents verts, cartes douces. Aucune référence d'application précise donnée.

</specifics>

<deferred>
## Deferred Ideas

- Palette alternative « moderne et audacieux » ou « sobre éditorial » : écartée au profit du style rassurant.
- Typage `Rappel` de `RappelCard` (TECH-01) : reporté hors v2.1.

</deferred>

---

*Phase: 7-Système de design*
*Context gathered: 2026-12-06*
