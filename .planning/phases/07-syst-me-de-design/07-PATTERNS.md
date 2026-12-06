# Phase 7: Système de design - Pattern Map

**Mapped:** 2026-12-06
**Files analyzed:** 20 (14 nouveaux, 6 modifiés + assets/pubspec)
**Analogs found:** 14 / 20 (6 sans analog = tokens/thème/tests unitaires purs, voir plus bas)

Package: `vigiconso` (imports `package:vigiconso/...` dans lib/ et test/ ; imports relatifs tolérés dans `scan_result_view.dart`). Commentaires et libellés en français.

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `lib/design/tokens/app_colors.dart` | config (tokens) | transform | `lib/main.dart` l.69-70 (`_brandRed`) | partial |
| `lib/design/tokens/app_spacing.dart` | config (tokens) | transform | aucun (constantes `kOfflineLimitText` dans `offline_empty_state.dart` l.5) | no analog |
| `lib/design/app_typography.dart` | config | transform | `lib/main.dart` (thème) | partial |
| `lib/design/app_theme.dart` | config | transform | `lib/main.dart` l.79-136 | exact (à factoriser) |
| `lib/design/risk.dart` | utility + ThemeExtension | transform | `lib/widgets/rappel_card.dart` l.238-255 `_riskColor` | exact (logique) |
| `lib/design/widgets/app_card.dart` | component | request-response | `lib/widgets/rappel_card.dart` l.49-62 | role-match |
| `lib/design/widgets/risk_badge.dart` | component | transform | `rappel_card.dart` l.152-175 (puce de risque) | exact |
| `lib/design/widgets/app_chip.dart` | component | transform | `rappel_card.dart` l.74-105 (badges NON LU/NOUVEAU) | role-match |
| `lib/design/widgets/app_button.dart` | component | request-response | aucun wrapper existant | no analog |
| `lib/design/widgets/section_header.dart` | component | transform | `home_screen.dart` `_buildSectionTitle` (l.306) | role-match |
| `lib/design/design.dart` (barrel) | config | - | aucun | no analog |
| `lib/main.dart` (modif) | config | - | lui-même | exact |
| `lib/widgets/rappel_card.dart` (modif) | component | request-response | lui-même | exact |
| `lib/screens/search_screen.dart` (modif l.443-458) | component | - | `rappel_card.dart` `_riskColor` (doublon) | exact |
| `lib/widgets/scan_result_view.dart` (modif) | component | transform | lui-même | exact |
| `lib/screens/{onboarding,home,categories,contact,favorites,barcode_scanner,rappel_details_page}.dart` (modif couleurs) | component | - | eux-mêmes | exact |
| `pubspec.yaml` + `assets/fonts/*` + `OFL.txt` | config | file-I/O | `pubspec.yaml` l.43-46 | exact |
| `test/design/{app_theme,risk,contrast,no_hardcoded_style,widgets}_test.dart` | test | - | `test/rappel_card_refresh_test.dart`, `test/helpers/*` | role-match |
| `test/helpers/pump_themed.dart` | test helper | - | `test/helpers/offline_overrides.dart` | role-match |

## Pattern Assignments

### `lib/design/app_theme.dart` (config, transform)

**Analog:** `lib/main.dart` lines 1-2, 79-136. Les deux ThemeData sont dupliqués ; extraire en `_build(ColorScheme cs)`.

**Imports** (main.dart l.1-2):
```dart
import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
```

**PageTransitions à conserver à l'identique** (main.dart l.86-94):
```dart
pageTransitionsTheme: const PageTransitionsTheme(
  builders: {
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
    TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
    TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
  },
),
```

**Card / NavigationBar themes à faire évoluer** (main.dart l.95-106; `CardThemeData` déjà le bon type):
```dart
cardTheme: CardThemeData(
  elevation: 3,
  shadowColor: Colors.black26,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
),
navigationBarTheme: NavigationBarThemeData(
  elevation: 8,
  shadowColor: Colors.black26,
  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
),
```
Cible: radius 20 (AppRadius.lg), élévation 1-2, ombre douce ; `fontFamily: 'Inter'`, `extensions: [RiskColors.light/dark]`, `useMaterial3: true` conservé. Sombre: différence d'ombre (`black26` clair, `black54` sombre, l.127).

### `lib/main.dart` (modif)

Remplacer l.69-70 (`_brandRed`) et les deux blocs ThemeData par :
```dart
theme: AppTheme.light,
darkTheme: AppTheme.dark,
themeMode: ThemeMode.system,   // inchangé l.77
```
Ne pas toucher `navigatorKey`, `builder: SyncTriggerHost/WidgetLinkHost`, `home:` (l.138-145). Supprimer l'import cupertino s'il passe dans `app_theme.dart`.

### `lib/design/risk.dart` (utility + ThemeExtension)

**Analog:** `lib/widgets/rappel_card.dart` l.238-255 (logique à déplacer telle quelle) :
```dart
final r = risque.toLowerCase();
if (r.contains('grave') || r.contains('sérieux') || r.contains('serieux') || r.contains('élevé')) return const Color(0xFFB71C1C);
if (r.contains('modéré') || r.contains('moyen')) return const Color(0xFFE65100);
if (r.contains('faible') || r.contains('bénin') || r.contains('benin')) return const Color(0xFF1B5E20);
return cs.primary;   // inconnu ; null -> cs.surfaceContainerHighest
```
Note: `null` donnait `surfaceContainerHighest`, texte inconnu donnait `primary`. `RiskLevel.fromText` doit conserver cette distinction (ou la documenter). Pas d'analog ThemeExtension dans le repo : utiliser RESEARCH.md Pattern 1 (copyWith + lerp obligatoires). Lecture: `Theme.of(context).extension<RiskColors>()!`. Hex clairs existants B71C1C/E65100/1B5E20 réutilisables ; sombres éclaircis (RESEARCH Pattern 3).

### `lib/design/widgets/risk_badge.dart` (component, transform)

**Analog:** `rappel_card.dart` l.152-175 (puce risque point + texte) :
```dart
if (risque != null && risque.isNotEmpty) ...[
  const SizedBox(height: 8),
  Row(children: [
    Container(width: 8, height: 8, margin: const EdgeInsets.only(right: 5),
      decoration: BoxDecoration(color: riskColor, shape: BoxShape.circle)),
    Flexible(child: Text(risque,
      style: TextStyle(color: riskColor, fontSize: 11, fontWeight: FontWeight.w600),
      maxLines: 2, overflow: TextOverflow.ellipsis)),
  ]),
],
```
Evolution: remplacer le point par `Icon(level.icon)` (D-04), garder `Flexible` + `maxLines: 2` + ellipsis (overflow avec Inter, pitfall 4), afficher le texte réel du rappel (pitfall 2), style via `textTheme.labelSmall` (>= 11).

### `lib/design/widgets/app_chip.dart` (component)

**Analog:** badges NON LU / NOUVEAU de `rappel_card.dart` l.74-105 :
```dart
Container(
  margin: const EdgeInsets.only(right: 6),
  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(20)),
  child: Text('NON LU', style: TextStyle(color: cs.onPrimary, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
),
```
Dupliqué 2 fois : factoriser en un badge/puce du système (textes `NON LU` et `NOUVEAU` exacts, fontSize 9 -> labelSmall 11).

### `lib/design/widgets/app_card.dart` (component)

**Analog:** `rappel_card.dart` l.49-62 :
```dart
return Card(
  margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
    side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.4)),
  ),
  clipBehavior: Clip.hardEdge,
  child: Semantics(label: '...', child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(12), child: ...))),
);
```
Garder `Semantics` côté `RappelCard` (label `'$title, $brand, $timeLabel${isRead ? '' : ', non lu'}'`), `InkWell` + `Clip.hardEdge`, `withValues(alpha:)` (jamais `withOpacity`). AppCard: radius `AppRadius.lg`, ombre douce (D-07) via cardTheme, `onTap` optionnel.

### `lib/widgets/rappel_card.dart` (modif)

Conserver: nom `RappelCard`, signature `({super.key, required dynamic rappel, required bool isRead, required VoidCallback onTap})`, textes `NON LU`/`NOUVEAU`, extraction des champs (l.23-31, `dynamic` reste, TECH-01 différé), `_timeAgo`, `OfflineImage`. Remplacer: `_riskColor` (supprimer), `Card` -> `AppCard`, puce risque -> `RiskBadge`, badges -> `AppChip`, `fontSize:` littéraux (9,11,12,15,10 l.86-221) -> `textTheme`. Corps vérifié par `test/rappel_card_refresh_test.dart` (`find.byType(RappelCard)`, `find.text('NON LU')`, `find.text('Listeria')`, `find.text('alimentation')`) et `favorites_offline_test`. `RappelCardShimmer` est dans `lib/widgets/shimmer_loading.dart` : ne pas renommer.

### `lib/screens/search_screen.dart` (modif)

Duplicate exact de `_riskColor` l.443-458 (même logique avec `if` sur une ligne). Supprimer et appeler `RiskLevel.fromText` / `RiskBadge`. Vérifier les appels de `_riskColor` dans le fichier avant suppression. Test: `test/search_screen_test.dart`, `search_offline_test.dart`.

### `lib/widgets/scan_result_view.dart` (modif)

Switch sur `ScanOutcome` (l.14-32) avec `Colors.red/green/grey` : mapper sur `RiskColors` (recalled -> grave, clear -> faible/succès) et `colorScheme.outline`/`onSurfaceVariant` pour neutre. Conserver icônes (déjà icône + texte, D-04). `const body = TextStyle(fontSize: 16, height: 1.5)` (l.54) -> `textTheme.bodyLarge`; `_content(Color color)` est `List<Widget>` avec `const` : retirer `const` quand on lit le thème. Conserver textes exacts (`'⚠️ ATTENTION: Produit rappelé!'`, etc.) : tests `scanner_offline_test.dart`. Pilotage par `ScanOutcome`, jamais par analyse de texte (docstring l.5-6).

### Couleurs en dur à migrer (liste complète, grep `Colors.(red|orange|green|amber)|Color(0x`)

| Fichier:ligne | Couleur | Cible recommandée |
|---|---|---|
| `main.dart:70` | `0xFFCC1421` | supprimer (seed bleu) |
| `onboarding_screen.dart:18,24,30` | CC1421 / 1565C0 / 2E7D32 | primary / secondary (vert) / tertiaire ; plus de rouge de marque |
| `home_screen.dart:306,319-331` | `Colors.red`, `.shade50/200` | primary ou `RiskColors`; `_buildSectionTitle(title, color)` -> `SectionHeader` |
| `home_screen.dart:564-566` | green/red/orange feature tiles | tokens `AppColors.categoryAccent` (structure inchangée) |
| `categories_screen.dart:22,29,35,54` | `'color': Colors.*` dans map | tokens accent |
| `contact_screen.dart:151-176` | red/green shade50/300/700 | `colorScheme.errorContainer/error`, vert succès du thème (via `_isError`) |
| `favorites_screen.dart:74` | pastille `Colors.red` | `colorScheme.error` |
| `barcode_scanner.dart:183` | `Colors.red` | `colorScheme.error` |
| `rappel_details_page.dart:138` | cœur `Colors.red` | Open Question RESEARCH (cœur: `colorScheme.error` toléré) |

### `pubspec.yaml` + assets

**Analog:** `pubspec.yaml` l.43-46 :
```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/images/
```
Ajouter sous `flutter:` le bloc `fonts:` (RESEARCH, section Standard Stack) ; `assets/fonts/` + `OFL.txt`. Pas de `google_fonts`.

### `lib/design/widgets/section_header.dart`, `app_button.dart`, `app_typography.dart`, tokens

**Analog partiel pour consommation du thème:** `lib/widgets/offline_empty_state.dart` l.14, 24-27, 66-69 (bon style à copier):
```dart
final cs = Theme.of(context).colorScheme;
style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
style: Theme.of(context).textTheme.titleMedium,
```
Ce fichier est un modèle de "pas de fontSize en dur" ; ne pas le modifier (phase 10). Spacings en dur à remplacer par `AppSpacing` : voir `EdgeInsets.all(32)` / `SizedBox(height: 16)` etc. (l.53, 65, 71). `AppButton` : envelopper `FilledButton`/`OutlinedButton` stylés via `filledButtonTheme`, pas de `Container+InkWell` (RESEARCH Don't Hand-Roll). Style de code: classes `StatelessWidget` avec `const` constructeurs `({super.key, ...})`.

### Tests (`test/design/*`, `test/helpers/pump_themed.dart`)

**Analog helper:** `test/helpers/offline_overrides.dart` (fonctions top-level exportées dans `test/helpers/`, imports `package:vigiconso/...` puis relatifs `'fake_connectivity.dart'`).
**Analog test widget:** `test/rappel_card_refresh_test.dart` l.1-60 :
```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'helpers/offline_overrides.dart';
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('...', (tester) async {
    await tester.pumpWidget(ProviderScope(overrides: [...offlineTestOverrides()],
      child: const MaterialApp(home: Scaffold(body: MesAlertesScreen()))));
    await tester.pumpAndSettle();
    expect(find.byType(RappelCard), findsOneWidget);
```
Pour `pumpThemed`: `MaterialApp(theme: AppTheme.light, darkTheme: AppTheme.dark, themeMode: brightness == dark ? ThemeMode.dark : ThemeMode.light, home: Scaffold(body: widget))`, avec `MediaQuery(textScaler: TextScaler.linear(1.3))` pour tests overflow. Les widgets du design system n'ont pas besoin de `ProviderScope`. Tests `app_theme/risk/contrast`: unit pur (`test()`, sans `testWidgets`), contraste via `Color.computeLuminance()`. `no_hardcoded_style_test`: lire sources avec `dart:io` (`Directory('lib/screens')`), regex sur `fontSize:` et `Colors\.(red|orange|green|amber)` ; attention: `lib/widgets/offline_empty_state.dart` n'en contient pas, mais des tailles `fontSize:` subsistent ailleurs (108 occurrences) : le périmètre du scan doit coller à ce qui est réellement migré en phase 7 (sinon test rouge).

## Shared Patterns

### Accès au thème dans les widgets
**Source:** `lib/widgets/offline_empty_state.dart` l.14, 24-27 (voir ci-dessus). **Apply to:** tous les widgets `lib/design/widgets/*` et les écrans migrés. Toujours `Theme.of(context).colorScheme` / `.textTheme`, et `.extension<RiskColors>()!` pour le risque.

### Opacité
**Source:** `rappel_card.dart` l.54, 262 : `cs.outlineVariant.withValues(alpha: 0.4)`. **Apply to:** tout nouveau code (`withOpacity` interdit, `flutter analyze` 0 issue).

### Texte de risque jamais seul par la couleur
**Source:** `rappel_card.dart` l.164-172 (texte réel affiché) + `scan_result_view.dart` (icône + texte). **Apply to:** `RiskBadge`, `scan_result_view`, `search_screen`.

### Contraintes de non-régression tests (403 existants)
Fichiers à relancer après migration : `rappel_card_refresh_test`, `favorites_offline_test`, `favorites_shimmer_test`, `search_screen_test`, `search_offline_test`, `scanner_offline_test`, `home_screen_states_test`, `home_offline_test`, `alertes_screen_test`, `mes_alertes_screen_test`, `rappel_details_widget_test`, `about_screen_contact_test`. Garder les `find.text` exacts et `find.byType(RappelCard|RappelCardShimmer)`. Aucun golden détecté dans `test/`.

## No Analog Found

| File | Role | Data Flow | Reason |
|---|---|---|---|
| `lib/design/tokens/app_spacing.dart` | config | - | Pas de tokens existants ; utiliser RESEARCH Code Examples (`abstract final class AppSpacing/AppRadius`) |
| `lib/design/widgets/app_button.dart` | component | - | Aucun wrapper de bouton ; boutons Material bruts dans les écrans |
| `RiskColors extends ThemeExtension` | model | - | Aucune `ThemeExtension` dans le repo ; RESEARCH Pattern 1 |
| `lib/design/design.dart` (barrel) | config | - | Aucun barrel : imports directs `package:vigiconso/...` ailleurs ; barrel reste optionnel |
| `app_typography.dart` | config | - | Aucun `TextTheme` central ; RESEARCH Code Examples (titleLarge 22/w700 etc.) |
| `test/design/*` unit tests | test | - | Pas de test de thème existant |

## Metadata

**Analog search scope:** `lib/` (tous), `test/`, `pubspec.yaml`
**Files scanned:** ~70 lib, 58 test (lecture directe : main.dart, rappel_card.dart, scan_result_view.dart, search_screen.dart l.435-465, offline_empty_state.dart, onboarding_screen.dart l.1-40, rappel_card_refresh_test.dart l.1-60, test/helpers/*)
**Pattern extraction date:** 2026-12-06
