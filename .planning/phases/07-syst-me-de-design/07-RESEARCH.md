# Phase 7: Système de design - Research

**Researched:** 2026-12-06
**Domain:** Flutter 3.47 / Material 3 : thème, tokens, composants partagés
**Confidence:** MEDIUM-HIGH (code lu directement ; API Flutter issue de l'expérience, non revérifiée via Context7 cette session)

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- D-01 : Identité claire et rassurante : blanc, **bleu profond** comme couleur de marque (remplace la graine rouge `0xFFCC1421` dans `lib/main.dart`), accents verts.
- D-02 : Le **rouge est réservé au risque grave** (et aux erreurs système). Le vert = confirmations/succès. Le bleu = marque et actions principales.
- D-03 : Niveaux **rouge (grave) / orange (modéré) / vert (faible)**, centralisés en un seul endroit, identiques partout.
- D-04 : Chaque niveau a **aussi une icône et un libellé**, jamais la couleur seule.
- D-05 : **Police embarquée** (assets, ex. Inter), pas de téléchargement à l'exécution (offline).
- D-06 : Une échelle typographique et une grille d'espacements uniques, appliquées via le thème (pas de tailles codées en dur dans les écrans).
- D-07 : **Cartes douces** : coins très arrondis, ombre légère.
- D-08 : Thème sombre **bleu nuit**, même identité, textes et boutons lisibles.

### Claude's Discretion
Teintes exactes (contrastes lisibles, cible AA vérifiée en phase 10), police précise et licence libre, valeurs d'espacements/rayons, organisation des fichiers dans `lib/`.

### Deferred Ideas (OUT OF SCOPE)
- Palettes alternatives (audacieuse / éditoriale).
- Typage `Rappel` de `RappelCard` (TECH-01) : hors v2.1.
- Refonte accueil (phase 8), autres écrans (phase 9), finitions/AA/animations (phase 10).
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| DSGN-01 | Identité claire + couleurs de risque cohérentes | `AppTheme.light`, `RiskLevel` + `RiskColors` (ThemeExtension) |
| DSGN-02 | Même identité en sombre, contrastes lisibles | `AppTheme.dark` bleu nuit, couleurs de risque dark-adaptées |
| DSGN-03 | Échelle typo + grille d'espacements communes | `AppSpacing`/`AppRadius` + `TextTheme` complet avec Inter |
| DSGN-04 | Cartes, boutons, puces, badges, en-têtes partagés | `lib/design/widgets/*`, migration de `RappelCard` et écrans |
</phase_requirements>

## Summary

L'app est Material 3 avec une seule graine rouge, deux `ThemeData` dupliqués dans `main.dart`, aucune typographie centralisée (108 occurrences de `fontSize:` dans `lib/`), ~24 `Colors.*` et 10 `Color(0x…)` en dur. La logique de couleur de risque est **dupliquée** dans `rappel_card.dart` (`_riskColor`) et `search_screen.dart` (~l.451) avec les mêmes hex (B71C1C / E65100 / 1B5E20) ; `scan_result_view.dart` et `rappel_details_page.dart` utilisent aussi des couleurs en dur. Aucun package de thème n'est nécessaire.

Approche : un dossier `lib/design/` (tokens + thème + widgets), `ColorScheme.fromSeed` avec seed bleu profond puis surcharges explicites (`copyWith`) pour garantir blanc / bleu / vert, et une `ThemeExtension<RiskColors>` portant les couleurs de risque clair/sombre. La police Inter est embarquée via `pubspec.yaml` `fonts:` (pas `google_fonts`, qui télécharge à l'exécution sauf bundling d'assets, source de risque offline).

**Primary recommendation:** Créer `lib/design/` avec `app_colors.dart`, `app_spacing.dart`, `app_typography.dart`, `app_theme.dart` (light/dark), `risk.dart` (enum + extension), et `widgets/` ; remplacer le thème de `main.dart` par `AppTheme.light/dark` ; migrer `RappelCard`, `search_screen`, `scan_result_view` vers `RiskBadge`.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary | Rationale |
|------------|-------------|-----------|-----------|
| Thème / tokens | Client (Flutter UI) | — | App 100 % cliente |
| Classification de risque (texte -> niveau) | Logique pure Dart (`lib/design/risk.dart`) | — | Testable unitairement, supprime la duplication |
| Police | Assets embarqués | — | Offline (D-05) |
| Composants partagés | Client (widgets) | — | Réutilisés par écrans |

## Standard Stack

Aucune nouvelle dépendance de code. [VERIFIED: pubspec.yaml lu]

| Élément | Version | Rôle |
|---------|---------|------|
| Flutter | 3.47.6 (stable) [VERIFIED: `flutter --version`] | Material 3 par défaut |
| Inter (variable ou statiques 400/500/600/700) | 4.x, licence SIL OFL [ASSUMED] | Police embarquée dans `assets/fonts/` |

**Non retenu :** `google_fonts` (même avec assets bundlés, ajoute une dépendance et un risque de fetch réseau ; D-05 demande l'embarqué pur).

Déclaration pubspec :
```yaml
flutter:
  fonts:
    - family: Inter
      fonts:
        - asset: assets/fonts/Inter-Regular.ttf
        - asset: assets/fonts/Inter-Medium.ttf
          weight: 500
        - asset: assets/fonts/Inter-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/Inter-Bold.ttf
          weight: 700
```
Le téléchargement des TTF (rsms.me/inter ou GitHub rsms/inter) est une étape manuelle/Bash du plan ; inclure le fichier `OFL.txt` de licence. Le web build embarque aussi les fonts déclarées.

## Architecture Patterns

### Structure recommandée
```
lib/design/
├── tokens/app_colors.dart      # palette brute (marque, risque light/dark)
├── tokens/app_spacing.dart     # AppSpacing (4/8/12/16/24/32), AppRadius
├── app_typography.dart         # TextTheme Inter unique
├── app_theme.dart              # AppTheme.light / AppTheme.dark
├── risk.dart                   # enum RiskLevel, RiskLevel.fromText(), RiskColors extension
└── widgets/
    ├── app_card.dart  app_button.dart  app_chip.dart
    ├── risk_badge.dart  section_header.dart
    └── (barrel) design.dart
```

### Pattern 1 : ThemeExtension pour le risque
```dart
@immutable
class RiskColors extends ThemeExtension<RiskColors> {
  final Color grave, modere, faible, onGrave, ...;
  // copyWith + lerp obligatoires
}
// ThemeData(extensions: [RiskColors.light]) ; lecture :
Theme.of(context).extension<RiskColors>()!
```
`RiskLevel.fromText(String?)` reprend exactement la logique actuelle (grave/sérieux/serieux/élevé ; modéré/moyen ; faible/bénin/benin ; sinon `inconnu` -> couleur primaire/neutre). Chaque niveau expose `icon` (ex. `Icons.dangerous`/`error`, `warning_amber`, `check_circle`) et `label` (D-04).

### Pattern 2 : Thème construit une seule fois
Une fonction `_build(ColorScheme cs)` partagée par light/dark (supprime la duplication actuelle de `pageTransitionsTheme`/`cardTheme`/`navigationBarTheme`). Elle définit `fontFamily: 'Inter'`, `textTheme`, `cardTheme` (radius 20, elevation 1-2, ombre douce), `filledButtonTheme`, `chipTheme`, `appBarTheme`, `inputDecorationTheme`, `navigationBarTheme`, `snackBarTheme`. Conserver `pageTransitionsTheme` existant à l'identique.

### Pattern 3 : Palette (recommandation, teintes à valider en visuel)
- Clair : primary `#0B3D91` (bleu profond), surface blanc, secondary/tertiary vert `#1E8E5A`, error rouge système. Fond `#FFFFFF`/`#F6F8FC`.
- Sombre : fond bleu nuit `#0B1426`, surface `#121E36`, primary bleu clair `#8FB4FF`, vert clair `#6FD3A0`.
- Risque clair : rouge `#B71C1C`, orange `#E65100` (existants, déjà sombres ; contraste texte blanc ok), vert `#1B5E20`. Sombre : variantes éclaircies (`#FF8A80`, `#FFB74D`, `#81C784`) pour lisibilité sur bleu nuit.
- Utiliser `ColorScheme.fromSeed(seedColor: bleu, ...).copyWith(primary:..., surface:..., ...)` ; ne pas se fier au seul seed (donne des teintes pastel / `surfaceTint` violacé). [ASSUMED]
- Le rouge ne doit plus servir de couleur de marque : `onboarding_screen.dart` (0xFFCC1421), `home_screen` ("Dernieres alertes" en `Colors.red`), icône favori `Colors.red` (cœur : conserver rouge ? décision recommandée : cœur = `colorScheme.error` ou primary ; tranché : bleu primary, voir Open Questions RESOLVED).

### Anti-patterns
- Passer `Colors.*` ou `fontSize:` dans les écrans : utiliser `Theme.of(context).textTheme.*` / tokens.
- `RiskLevel` basé sur la couleur seule.
- Ajouter une `useMaterial3: false`.

## Don't Hand-Roll

| Problème | Ne pas construire | Utiliser | Pourquoi |
|----------|-------------------|----------|----------|
| Variantes de couleurs claires/sombres | tables manuelles complètes | `ColorScheme.fromSeed` + `copyWith` | Rôles M3 cohérents |
| Couleurs custom thémées | singleton global | `ThemeExtension` | lerp, switch clair/sombre auto |
| Boutons/puces | `Container`+`InkWell` | `FilledButton`, `FilterChip`, `ActionChip` stylés via thème | Accessibilité, focus, ripple |
| Police | fetch réseau | `fonts:` pubspec | offline |

## Runtime State Inventory

Non applicable (pas de renommage/migration de données). Seule la couleur de marque change ; l'icône launcher (`flutter_icons`) reste rouge ? À signaler : `assets/images/icon.png` et `logo.png` peuvent être rouges ; hors périmètre mais à vérifier visuellement (Open Question).

## Common Pitfalls

1. **Tests cassés par changement de composant** : `rappel_card_refresh_test.dart` cherche `find.byType(RappelCard)` et `find.text('NON LU')` ; `favorites_offline_test` instancie `RappelCard(rappel:, isRead:, onTap:)` ; plusieurs tests cherchent `RappelCardShimmer`. Conserver le nom `RappelCard`, sa signature, les textes `NON LU`/`NOUVEAU`, et `RappelCardShimmer`. Faire de `RappelCard` un consommateur de `AppCard` + `RiskBadge`, pas un renommage.
2. **Libellé de risque** : le badge doit afficher le texte réel du rappel (`risque`) en plus de l'icône, sinon régression sur les tests qui cherchent ce texte. Le niveau ne dicte que couleur + icône.
3. **Fonts dans `flutter test`** : Inter s'affiche en Ahem dans les tests ; pas d'impact sur les `find.text`. Vérifier qu'aucun golden n'existe (aucun détecté).
4. **Débordement avec Inter** (plus large que Roboto) : tester `maxLines`/`Flexible` sur cartes et puces ; tester `textScaleFactor` 1.3 pour overflow.
5. **`fromSeed` en dark** : surfaces gris-bleu génériques, pas « bleu nuit » : surcharger `surface`, `surfaceContainer*`, `scaffoldBackgroundColor`.
6. **`CardThemeData`** (Flutter 3.27+) est le bon type ; `cardTheme` accepte `CardThemeData` : déjà utilisé dans le code [VERIFIED: main.dart].
7. **`withOpacity` déprécié** : utiliser `withValues(alpha:)` (déjà le style du repo) pour passer `flutter analyze` à 0 issue.
8. **Migration trop large** : D-contexte limite à « là où ils remplacent un équivalent ». Ne pas refondre les mises en page (phases 8/9). Les couleurs de catégories (`categories_screen`, `home_screen` feature tiles) : mapper sur des couleurs du thème/accents (tokens `AppColors.categoryAccent`) sans changer la structure.
9. **Texte sur fond coloré** : calculer `onX` explicitement pour chaque niveau de risque.

## Code Examples

```dart
// risk.dart
enum RiskLevel { grave, modere, faible, inconnu;
  static RiskLevel fromText(String? t) {
    if (t == null) return inconnu;
    final r = t.toLowerCase();
    if (r.contains('grave')||r.contains('sérieux')||r.contains('serieux')||r.contains('élevé')) return grave;
    if (r.contains('modéré')||r.contains('moyen')) return modere;
    if (r.contains('faible')||r.contains('bénin')||r.contains('benin')) return faible;
    return inconnu;
  }
}

// RiskBadge : icône + libellé + couleur
Widget build(ctx) { final rc = Theme.of(ctx).extension<RiskColors>()!; ... Row([Icon(level.icon), Text(label)]) }
```

Spacing : `abstract final class AppSpacing { static const xs=4.0, sm=8.0, md=12.0, lg=16.0, xl=24.0, xxl=32.0; }`, `AppRadius { sm=8, md=12, lg=20, pill=999 }`.

Typo : `titleLarge 22/w700`, `titleMedium 16/w600`, `bodyLarge 16`, `bodyMedium 14`, `bodySmall 12`, `labelSmall 11/w600` : remplace les `fontSize: 9..15` éparpillés (les micro-tailles 9-10 passent à >= 11, limite lisibilité).

## State of the Art

| Ancien | Actuel | Impact |
|--------|--------|--------|
| `withOpacity` | `withValues(alpha:)` | analyze propre |
| `CardTheme` | `CardThemeData` | déjà adopté |
| `ThemeData.colorScheme` seul pour couleurs custom | `ThemeExtension` | risque light/dark |

## Assumptions Log

| # | Claim | Section | Risk |
|---|-------|---------|------|
| A1 | Inter est SIL OFL 1.1, TTF disponibles sur GitHub rsms/inter | Stack | Licence/dispo ; vérifier lors du téléchargement |
| A2 | `fromSeed` seul ne donne pas blanc/bleu fidèle ; `copyWith` requis | Patterns | Rendu à ajuster |
| A3 | Teintes hex proposées respectent ~AA | Patterns | Vérification formelle phase 10 |
| A4 | Pas de goldens dans les tests (grep partiel) | Pitfalls | Tests visuels à régénérer |

## Open Questions (RESOLVED)

1. Cœur de favori : rouge (erreur/grave réservés) ou bleu/primary ? Recommandation : `colorScheme.error` rouge conservé pour le cœur plein est toléré (convention universelle) ; à confirmer par l'utilisateur.
   RESOLVED: cœur = bleu `colorScheme.primary` par défaut (plan 07-07) ; le rouge reste réservé au risque grave et aux erreurs. Choix du planificateur, absent de CONTEXT.md — modifiable avant exécution.
2. Icône d'app / `logo.png` rouges ? Hors périmètre, à signaler à l'utilisateur.
   RESOLVED: hors périmètre, signalé au checkpoint du plan 07-09.
3. Taille minimale de police : monter les micro-textes (9-10 px) à 11 px : accord implicite via D-06.
   RESOLVED: 11 px minimum (`labelSmall`), plan 07-01.

## Environment Availability

| Dépendance | Requis par | Dispo | Version | Fallback |
|------------|-----------|-------|---------|----------|
| Flutter SDK | build/tests | ✓ | 3.47.6 | — |
| Fichiers TTF Inter | D-05 | ✗ (à télécharger) | — | Si réseau indisponible : police système (Roboto) via `fontFamily` absent, à signaler |

## Validation Architecture

### Test Framework
| Property | Value |
|----------|-------|
| Framework | flutter_test (SDK), 403 tests existants |
| Config file | aucun (défaut Flutter) |
| Quick run command | `flutter test test/design` |
| Full suite command | `flutter test && flutter analyze` |

### Phase Requirements -> Test Map
| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DSGN-01 | `AppTheme.light` : primary bleu, pas rouge ; `RiskColors` grave/modéré/faible distincts et uniques | unit | `flutter test test/design/app_theme_test.dart` | ❌ Wave 0 |
| DSGN-01 | `RiskLevel.fromText` couvre tous les mots-clés + null/inconnu | unit | `flutter test test/design/risk_test.dart` | ❌ Wave 0 |
| DSGN-02 | `AppTheme.dark` brightness dark, `RiskColors.dark` ; contraste >= 4.5 texte/fond (calcul via `computeLuminance`) pour primary/onPrimary et chaque niveau de risque, en clair et sombre | unit | `flutter test test/design/contrast_test.dart` | ❌ Wave 0 |
| DSGN-03 | `fontFamily == 'Inter'`, textTheme complet, pubspec déclare la police ; aucun `fontSize:` littéral ni `Colors.red/orange/green/amber` dans `lib/screens` et `lib/widgets` (test de scan source) | unit | `flutter test test/design/no_hardcoded_style_test.dart` | ❌ Wave 0 |
| DSGN-04 | `RiskBadge` affiche icône + libellé pour chaque niveau en clair/sombre ; `AppCard`, `AppButton`, `AppChip`, `SectionHeader` pumpés sans overflow (textScale 1.3) | widget | `flutter test test/design/widgets_test.dart` | ❌ Wave 0 |
| DSGN-04 | `RappelCard` utilise `RiskBadge`/`AppCard` ; tests existants verts | widget | `flutter test test/rappel_card_refresh_test.dart test/favorites_offline_test.dart` | ✅ |

### Sampling Rate
- Par tâche : `flutter test test/design` + tests concernés
- Par vague : `flutter test` + `flutter analyze` (0 issue)
- Gate de phase : suite complète verte (403 + nouveaux)

### Wave 0 Gaps
- [ ] `test/design/` : 5 fichiers ci-dessus
- [ ] Helper `pumpThemed(tester, widget, brightness)` dans `test/helpers/`
- Pas d'install de framework.
- Vérification visuelle clair/sombre (manuelle, `flutter run -d windows`) : justifiée car goût esthétique.

## Security Domain

Phase purement visuelle : pas d'authentification, entrée, ni crypto. ASVS V5 : aucune nouvelle entrée ; seul point : ne pas charger de police/asset distant (D-05, intégrité). Aucune menace nouvelle.

## Sources

### Primary
- Code du dépôt : `lib/main.dart`, `lib/widgets/rappel_card.dart`, `lib/screens/*`, `pubspec.yaml`, tests `test/` [VERIFIED]
- `flutter --version` [VERIFIED]

### Secondary / Tertiary
- Connaissances Flutter Material 3 (ThemeExtension, CardThemeData, fonts pubspec) [ASSUMED, non revérifiées via Context7 cette session]

## Metadata

**Confidence:** stack MEDIUM-HIGH (aucune dépendance) ; architecture HIGH (alignée sur le code) ; pitfalls HIGH (tests lus).
**Research date:** 2026-12-06 ; **Valid until:** 30 jours.
