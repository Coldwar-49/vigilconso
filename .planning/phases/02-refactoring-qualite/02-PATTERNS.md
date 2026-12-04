# Phase 2: Refactoring & Qualité Technique - Pattern Map

**Mapped:** 2026-06-18
**Files analyzed:** 14 (6 new, 8 modified)
**Analogs found:** 14 / 14

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `lib/models/rappel.dart` | model | transform | `lib/utils/constants.dart` (typed class) | partial |
| `lib/providers/rappel_provider.dart` | provider | request-response | `lib/services/rappel_service.dart` | role-match |
| `lib/providers/favorites_provider.dart` | provider | CRUD | `lib/services/favorites_service.dart` | role-match |
| `lib/utils/image_utils.dart` | utility | transform | `lib/utils/build_context_extensions.dart` | role-match |
| `lib/utils/date_utils.dart` | utility | transform | `lib/services/rappel_service.dart` (parseDate) | exact (extraction) |
| `newsletter-api/index.js` | route/controller | request-response | `newsletter-api/index.js` `/newsletter` route | exact |
| `lib/main.dart` | config/bootstrap | — | `lib/main.dart` itself | exact (modification) |
| `lib/services/favorites_service.dart` | service | CRUD | `lib/services/search_history_service.dart` | role-match |
| `lib/screens/barcode_scanner.dart` | screen | request-response | `lib/screens/rappel_screen.dart` (HTTP call) | role-match |
| `lib/screens/contact_screen.dart` | screen | request-response | `lib/services/subscribe_to_newsletter.dart` (HTTP) | partial |
| `lib/screens/rappel_details_page.dart` | screen | request-response | `lib/screens/rappel_details_page.dart` itself | exact (modification) |
| `lib/screens/home_screen.dart` | screen | request-response | `lib/screens/rappel_screen.dart` | exact |
| `lib/screens/rappel_screen.dart` | screen | request-response | `lib/screens/rappel_screen.dart` itself | exact (modification) |
| `lib/screens/favorites_screen.dart` | screen | CRUD | `lib/screens/favorites_screen.dart` itself | exact (modification) |

---

## Pattern Assignments

### `lib/models/rappel.dart` (model, transform)

**Analog:** `lib/services/rappel_service.dart` — the service already accesses every field from the API Map.

**Imports pattern** (lines 1-6 of rappel_service.dart):
```dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/utils/constants.dart';
```
For the model file, only `foundation.dart` is needed (for `@immutable` or `debugPrint`). No external imports required.

**Core model pattern** — field access pattern extracted from rappel_service.dart (lines 83-101) and rappel_details_page.dart (lines 40, 70-80):
```dart
// Fields the existing code accesses via Map (confirmed real usage):
rappel['libelle']                                    // primary title
rappel['marque_produit']                             // brand (NOT nom_marque — v2 field)
rappel['modeles_ou_references']                      // model ref
rappel['categorie_produit']                          // category
rappel['date_publication']                           // ISO string
rappel['date_debut_commercialisation']               // start date
rappel['date_date_fin_commercialisation']            // end date
rappel['date_de_fin_de_la_procedure_de_rappel']     // recall end date
rappel['motif_rappel']                               // recall reason
rappel['risques_encourus']                           // risk (String or List)
rappel['conduites_a_tenir_par_le_consommateur']     // consumer actions
rappel['conditionnements']                           // lots/packaging
rappel['liens_vers_les_images']                      // image URL(s)
rappel['lien_vers_la_fiche_rappel']                 // official URL (full URL, NOT numeric ID)
rappel['lien_vers_affichette_pdf']                  // PDF URL
rappel['reference_fiche']                            // DOES NOT EXIST in v2 — map to lien_vers_la_fiche_rappel
```

**Null-safe access pattern** (from rappel_service.dart lines 84-92):
```dart
// Existing safe null access (copy this pattern in fromJson):
final results = List<dynamic>.from(data['results'] ?? []);
final title = rappel['libelle'] ?? rappel['libelle_produit'] ?? 'Produit sans nom';
final brand = (rappel['marque_produit'] ?? rappel['nom_marque'] ?? '').toString();
```

**Identity key pattern** (from favorites_service.dart lines 18, 27, 37):
```dart
// Current identity key — to migrate to id.toString() in new model:
final id = rappel['reference_fiche'] ?? rappel['libelle'] ?? '';
```

**Backwards-compat toJson** — screens not yet migrated pass `Map<String, dynamic>` to `RappelDetailsPage(rappel: rappel)`. The `Rappel` class must implement `toJson()` to produce the same map shape the existing screens consume.

---

### `lib/providers/rappel_provider.dart` (provider, request-response)

**Analog:** `lib/services/rappel_service.dart` — the AsyncNotifier wraps this service's static methods.

**Imports pattern** — to copy from rappel_service.dart imports, replacing service-specific imports with provider imports:
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';          // NEW model
import 'package:vigiconso/services/rappel_service.dart'; // wraps the static service
```

**Core Riverpod AsyncNotifier pattern** — derived from research Pattern 1, grounded in how rappel_service.dart already returns `{'results': ..., 'error': ...}`:
```dart
// Copy the error-check shape from rappel_screen.dart lines 89-99:
final result = await RappelService.fetchRappels(categoryKey: widget.categoryKey, ...);
if (result.containsKey('error')) {
  setState(() { _errorMessage = result['error']; });
  return;
}
final results = List<dynamic>.from(result['results'] ?? []);

// Translate to AsyncNotifier:
class RappelNotifier extends AsyncNotifier<List<Rappel>> {
  @override
  Future<List<Rappel>> build() async {
    final result = await RappelService.fetchRappels(categoryKey: 'all');
    if (result.containsKey('error')) throw Exception(result['error']);
    return (result['results'] as List).map(Rappel.fromJson).toList();
  }
}
final rappelServiceProvider =
    AsyncNotifierProvider<RappelNotifier, List<Rappel>>(RappelNotifier.new);
```

**refresh() method pattern** — mirrors `_loadRappels()` in rappel_screen.dart lines 80-104:
```dart
Future<void> refresh({String categoryKey = 'all', bool forceRefresh = false}) async {
  state = const AsyncValue.loading();
  state = await AsyncValue.guard(() async {
    final result = await RappelService.fetchRappels(
      categoryKey: categoryKey,
      forceRefresh: forceRefresh,
    );
    if (result.containsKey('error')) throw Exception(result['error']);
    return (result['results'] as List).map(Rappel.fromJson).toList();
  });
}
```

---

### `lib/providers/favorites_provider.dart` (provider, CRUD)

**Analog:** `lib/services/favorites_service.dart` — wraps existing static CRUD methods.

**Imports pattern:**
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/services/favorites_service.dart';
```

**Core pattern** — mirrors favorites_service.dart's `getFavorites()` (lines 7-13), mapped to AsyncNotifier:
```dart
class FavoritesNotifier extends AsyncNotifier<List<Rappel>> {
  @override
  Future<List<Rappel>> build() async {
    final maps = await FavoritesService.getFavorites();
    return maps.map(Rappel.fromJson).toList();
  }

  Future<void> toggle(Map<String, dynamic> rappelMap) async {
    await FavoritesService.toggleFavorite(rappelMap);  // Lock handled inside service
    ref.invalidateSelf();  // triggers rebuild — re-calls build()
  }
}
final favoritesProvider =
    AsyncNotifierProvider<FavoritesNotifier, List<Rappel>>(FavoritesNotifier.new);
```

---

### `lib/utils/image_utils.dart` (utility, transform)

**Analog:** The `_proxiedUrl()` private method duplicated in 3 files. Canonical source: `lib/screens/rappel_screen.dart` lines 150-153.

**Exact code to extract** (rappel_screen.dart lines 150-153):
```dart
/// Proxy wsrv.nl pour corriger le chargement des images sur toutes les plateformes
String _proxiedUrl(String url) {
  final encoded = Uri.encodeComponent(url);
  return 'https://wsrv.nl/?url=$encoded&output=jpg&q=85';
}
```

**Same in rappel_details_page.dart** (lines 313-316) — same logic, different method name `_proxiedImageUrl`.
**Same in favorites_screen.dart** (lines 51-54) — identical.
**Same in home_screen.dart** (lines 377-380) — identical.

**Target utility signature:**
```dart
// lib/utils/image_utils.dart
class ImageUtils {
  ImageUtils._();  // private constructor — pure static utility
  static String proxiedUrl(String url) {
    final encoded = Uri.encodeComponent(url);
    return 'https://wsrv.nl/?url=$encoded&output=jpg&q=85';
  }
}
```

**Import pattern to use in all 4 screens after extraction:**
```dart
import 'package:vigiconso/utils/image_utils.dart';
// Replace: _proxiedUrl(url) / _proxiedImageUrl(url)
// With:    ImageUtils.proxiedUrl(url)
```

---

### `lib/utils/date_utils.dart` (utility, transform)

**Analog:** `lib/services/rappel_service.dart` — `parseDate()` is already public (line 204).

**Exact code to delegate to** (rappel_service.dart lines 204-220):
```dart
static DateTime? parseDate(String dateStr) {
  if (dateStr.isEmpty) return null;
  try { return DateTime.parse(dateStr); } catch (_) {}
  try {
    final parts = dateStr.split('/');
    if (parts.length == 3) {
      return DateTime(int.parse(parts[2]), int.parse(parts[1]), int.parse(parts[0]));
    }
  } catch (_) {}
  return null;
}
```

**Target utility — thin delegation wrapper:**
```dart
// lib/utils/date_utils.dart
import 'package:vigiconso/services/rappel_service.dart';

class DateUtils {
  DateUtils._();
  static DateTime? parseDate(String dateStr) => RappelService.parseDate(dateStr);
}
```

**Usage in screens** (rappel_screen.dart lines 65-66 uses `RappelService.parseDate` directly — migrate to `DateUtils.parseDate`):
```dart
import 'package:vigiconso/utils/date_utils.dart';
// Replace: RappelService.parseDate(x)  in screens
// With:    DateUtils.parseDate(x)
```

---

### `newsletter-api/index.js` (route, request-response) — ADD `/contact` endpoint

**Analog:** `newsletter-api/index.js` — the existing `/newsletter` POST route (lines 89-141). Copy its structure exactly.

**Existing route structure to copy** (lines 89-141):
```javascript
app.post('/newsletter', async (req, res) => {
  const { email } = req.body;
  // 1. Validate input
  if (!email || !isValidEmail(email)) {
    return res.status(400).json({ message: 'Email invalide.' });
  }
  // 2. Business logic
  // ...
  try {
    // 3. Use transporter.sendMail (already configured lines 33-41)
    await transporter.sendMail({ from: ..., to: ..., subject: ..., ... });
    return res.status(200).json({ message: 'Inscription réussie !' });
  } catch (error) {
    console.error('Erreur newsletter:', error.message);
    return res.status(500).json({ message: 'Erreur inscription. Réessayez.' });
  }
});
```

**New `/contact` route** — copy the try/catch + transporter.sendMail pattern, adapt fields:
```javascript
// INSERT after line 141 (after /newsletter route, before /send-email)
app.post('/contact', async (req, res) => {
  const { name, email, subject, message } = req.body;
  if (!name || !email || !subject || !message) {
    return res.status(400).json({ message: 'Champs requis manquants.' });
  }
  if (!isValidEmail(email)) {           // reuse isValidEmail (line 16)
    return res.status(400).json({ message: 'Email invalide.' });
  }
  try {
    await transporter.sendMail({        // reuse transporter (lines 33-41)
      from: `VigilConso <${process.env.FROM_EMAIL}>`,
      to: process.env.FROM_EMAIL,       // sends to admin inbox
      replyTo: email,
      subject: `[Contact VigilConso] ${subject}`,
      text: `De: ${name} <${email}>\n\n${message}`,
    });
    return res.status(200).json({ message: 'Message envoyé avec succès.' });
  } catch (error) {
    console.error('Erreur contact:', error.message);
    return res.status(500).json({ message: "Erreur d'envoi. Réessayez." });
  }
});
```

**Utilities already available at route level** (lines 16, 33-41):
- `isValidEmail` — regex validator, defined line 16
- `transporter` — nodemailer SMTP transport, configured lines 33-41
- `process.env.FROM_EMAIL` — sender/admin email

---

### `lib/main.dart` (config/bootstrap) — ADD ProviderScope + dart-define

**Analog:** `lib/main.dart` itself — modification only.

**Current runApp** (lines 27-28):
```dart
runApp(RappelConsoApp(showOnboarding: !onboardingShown));
```

**After modification** — wrap with ProviderScope:
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
// ...
runApp(
  ProviderScope(
    child: RappelConsoApp(showOnboarding: !onboardingShown),
  ),
);
```

**Current hardcoded App ID** (line 7):
```dart
const String _oneSignalAppId = 'eb3fd80e-1a70-468f-ab2e-e1d2eb9592ab';
```

**After modification** — dart-define:
```dart
const String _oneSignalAppId = String.fromEnvironment(
  'ONESIGNAL_APP_ID',
  defaultValue: '',
);
```

**Guard to add** (line 13 — wrap the initialize call):
```dart
if (_oneSignalAppId.isNotEmpty) {
  NotificationService.initialize(_oneSignalAppId);
}
```

---

### `lib/services/favorites_service.dart` (service, CRUD) — ADD Lock

**Analog:** `lib/services/search_history_service.dart` — same static service + SharedPreferences pattern (lines 1-28). Also the existing favorites_service.dart itself.

**Existing SharedPreferences write pattern** (favorites_service.dart lines 15-22):
```dart
static Future<void> addFavorite(Map<String, dynamic> rappel) async {
  final prefs = await SharedPreferences.getInstance();
  final favorites = await getFavorites();
  // ... check ...
  favorites.add(rappel);
  await prefs.setString(_key, jsonEncode(favorites));  // ← race condition here
}
```

**Lock addition pattern** — add at class level:
```dart
import 'package:synchronized/synchronized.dart';

class FavoritesService {
  static final _lock = Lock();     // ← ADD: class-level singleton Lock
  static const String _key = 'favorites';

  // Public API acquires lock once:
  static Future<void> toggleFavorite(Map<String, dynamic> rappel) async {
    await _lock.synchronized(() async {     // ← WRAP
      final id = rappel['reference_fiche'] ?? rappel['libelle'] ?? '';
      final already = await _isFavoriteUnlocked(id);
      if (already) {
        await _removeFavoriteUnlocked(id);
      } else {
        await _addFavoriteUnlocked(rappel);
      }
    });
  }

  // Private helpers do NOT call _lock.synchronized() (avoid deadlock — Pitfall 6):
  static Future<bool> _isFavoriteUnlocked(String id) async { ... }
  static Future<void> _addFavoriteUnlocked(Map<String, dynamic> rappel) async { ... }
  static Future<void> _removeFavoriteUnlocked(String id) async { ... }
}
```

---

### `lib/screens/barcode_scanner.dart` (screen, request-response) — MIGRATE API v2.1

**Analog:** `lib/screens/barcode_scanner.dart` itself + `lib/services/rappel_service.dart` HTTP pattern.

**Current broken HTTP call** (barcode_scanner.dart lines 127-133):
```dart
final response = await http.get(
  Uri.parse('https://data.economie.gouv.fr/api/records/1.0/search/?dataset=rappelconso0&q=$barcode&rows=5'),
).timeout(const Duration(seconds: 10));
if (response.statusCode == 200) {
  final data = json.decode(response.body);
  if (data['nhits'] > 0) { ... data['records'][i]['fields'] ... }
```

**Correct v2.1 HTTP pattern** — copy from rappel_service.dart (lines 79-83):
```dart
final response = await http
    .get(Uri.parse(apiUrl))
    .timeout(const Duration(seconds: 15));
if (response.statusCode == 200) {
  final data = jsonDecode(response.body);
  final results = List<dynamic>.from(data['results'] ?? []);   // ← flat objects, no ['fields']
```

**New endpoint to use** (from RESEARCH.md Pattern 7):
```dart
const dataset = 'rappelconso-v2-gtin-trie';
final base = 'https://data.economie.gouv.fr/api/explore/v2.1/catalog/datasets/$dataset';
final where = Uri.encodeQueryComponent('gtin="$barcode"');
final url = '$base/records?where=$where&limit=5';
```

**Field names changed** (v1 → v2.1):
```
v1 fields (broken): nhits, records[i]['fields'], nom_de_la_marque_du_produit, reference_fiche, motif_du_rappel, date_de_publication
v2.1 fields (use):  total_count, results[i] (flat), marque_produit, lien_vers_la_fiche_rappel, motif_rappel, date_publication
```

**Camera lifecycle fix** — copy `WidgetsBindingObserver` pattern from existing `initState/dispose`:
```dart
// Current (lines 20-38): no WidgetsBindingObserver
// Add:
class _BarcodeScannerPageState extends State<BarcodeScannerPage>
    with WidgetsBindingObserver {
  late MobileScannerController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(autoStart: false);  // ← key: no autoStart
    _requestCameraPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _controller.start();
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive)
      _controller.stop();
  }
}
```

---

### `lib/screens/contact_screen.dart` (screen, request-response) — REPLACE Future.delayed

**Analog:** `lib/services/rappel_service.dart` — HTTP call + try/catch + timeout pattern.

**Current fake send** (contact_screen.dart lines 300-325):
```dart
Future<void> _sendMessage() async {
  if (!_formKey.currentState!.validate()) return;
  setState(() { _isSending = true; _statusMessage = null; });
  await Future.delayed(const Duration(seconds: 2));  // ← REMOVE THIS
  setState(() { _isSending = false; _isError = false; _statusMessage = 'Envoyé...'; });
}
```

**Real HTTP pattern** — copy from rappel_service.dart (lines 79-116):
```dart
Future<void> _sendMessage() async {
  if (!_formKey.currentState!.validate()) return;
  setState(() { _isSending = true; _statusMessage = null; });
  try {
    const newsletterApiUrl = String.fromEnvironment(
      'NEWSLETTER_API_URL',
      defaultValue: 'http://10.0.2.2:3000',   // Android emulator localhost alias
    );
    final response = await http.post(
      Uri.parse('$newsletterApiUrl/contact'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'subject': _subjectController.text.trim(),
        'message': _messageController.text.trim(),
      }),
    ).timeout(const Duration(seconds: 10));
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode == 200) {
      setState(() { _isSending = false; _isError = false; _statusMessage = body['message'] as String; });
      _nameController.clear(); _emailController.clear();
      _subjectController.clear(); _messageController.clear();
    } else {
      setState(() { _isSending = false; _isError = true; _statusMessage = body['message'] as String? ?? 'Erreur serveur.'; });
    }
  } catch (e) {
    setState(() { _isSending = false; _isError = true; _statusMessage = 'Erreur réseau. Réessayez.'; });
  }
}
```

**Imports to add:**
```dart
import 'dart:convert';
import 'package:http/http.dart' as http;
```

---

### `lib/screens/rappel_details_page.dart` (screen, request-response) — ENRICH + fix URLs

**Analog:** `lib/screens/rappel_details_page.dart` itself — modification.

**Card section pattern** already used (lines 351-408) — copy this structure for the two new sections:
```dart
Widget _buildSectionCard({required String title, required Widget content, Color? cardColor}) {
  return Card(
    color: cardColor,
    elevation: 4,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const Divider(),
        content,
      ]),
    ),
  );
}
```

**Date info row pattern** — copy `_buildInfoRow` (lines 582-611):
```dart
Widget _buildInfoRow(String label, dynamic value) {
  // ... handles null, List, String → 'Non spécifié' fallback
}
// Use for:
_buildInfoRow('Publié', widget.rappel['date_publication']),
_buildInfoRow('Début commercialisation', widget.rappel['date_debut_commercialisation']),
_buildInfoRow('Fin commercialisation', widget.rappel['date_date_fin_commercialisation']),
_buildInfoRow('Fin de rappel', widget.rappel['date_de_fin_de_la_procedure_de_rappel']),
```

**Lots concernés section** — show only if `conditionnements` non-null:
```dart
final lots = widget.rappel['conditionnements']?.toString() ?? '';
if (lots.isNotEmpty) _buildLotsSection(lots),
```

**Fix broken officialPage URL** (lines 87-93 — `reference_fiche` is null in v2):
```dart
// Current (broken for v2):
final ref = widget.rappel['reference_fiche'] ?? '';
final uri = Uri.parse('https://rappel.conso.gouv.fr/fiche-rappel/$ref');

// Fix: use the full URL from the v2 field directly:
final officialUrl = widget.rappel['lien_vers_la_fiche_rappel']?.toString() ?? '';
if (officialUrl.isNotEmpty) {
  final uri = Uri.parse(officialUrl);
  if (await canLaunchUrl(uri)) await launchUrl(uri, mode: LaunchMode.externalApplication);
}
```

**Action bar sticky** — place AFTER `SingleChildScrollView`, using `bottomNavigationBar` or a `Stack`+`Positioned`:
```dart
// Pattern from existing _buildContactInfo buttons (lines 563-577):
SizedBox(
  width: double.infinity,
  child: OutlinedButton.icon(
    icon: const Icon(Icons.open_in_new, size: 18),
    label: const Text('Voir la fiche officielle'),
    onPressed: _openOfficialPage,
    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 12)),
  ),
),
```

**Replace `_proxiedImageUrl` with `ImageUtils.proxiedUrl`** (lines 313-316):
```dart
// Remove _proxiedImageUrl() method entirely
// In _buildNetworkImageWithFallback (line 323):
final imageUrl = ImageUtils.proxiedUrl(url);  // ← was _proxiedImageUrl(url)
```

---

### `lib/screens/home_screen.dart` (screen, request-response) — ConsumerStatefulWidget

**Analog:** `lib/screens/rappel_screen.dart` — the definitive `StatefulWidget` → `ConsumerStatefulWidget` migration example.

**StatefulWidget → ConsumerStatefulWidget migration** (copy from RESEARCH.md Pattern 3):
```dart
// Before (home_screen.dart lines 17-21):
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> { ... }

// After:
class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends ConsumerState<HomeScreen> { ... }
```

**Import to add:**
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/utils/image_utils.dart';
```

**Remove `_proxiedUrl` method** (home_screen.dart lines 377-380) — replace all 1 call site with `ImageUtils.proxiedUrl(rawImageUrl!)`.

**AsyncValue.when pattern** — for the latest alerts section, the `_isLoadingLatest` boolean state can stay (home screen loads from `fetchLatestRappels`, not from `rappelServiceProvider`) — only the provider watch is needed for shared state. The `_loadLatestRappels` method is retained but can optionally delegate.

---

### `lib/screens/rappel_screen.dart` (screen, request-response) — ConsumerStatefulWidget

**Analog:** `lib/screens/rappel_screen.dart` itself — modification.

**Same ConsumerStatefulWidget migration** as home_screen.dart.

**Remove `_proxiedUrl` method** (rappel_screen.dart lines 150-153) — replace all call sites with `ImageUtils.proxiedUrl(url)`.

**Delegate HTTP to provider** — replace `_loadRappels()` body:
```dart
// Current (rappel_screen.dart lines 80-104): calls RappelService directly
// After: use ref.read(rappelServiceProvider.notifier).refresh(...)
Future<void> _loadRappels() async {
  await ref.read(rappelServiceProvider.notifier).refresh(
    categoryKey: widget.categoryKey,
    forceRefresh: false,
  );
}
```

**AsyncValue.when in build** — replace `_isLoading` boolean (line 514):
```dart
// Current:
_isLoading ? ListView.builder(...shimmer...) : ...

// After (watch the provider):
final rappelsAsync = ref.watch(rappelServiceProvider);
return rappelsAsync.when(
  loading: () => ListView.builder(itemCount: 6, itemBuilder: (_, __) => const RappelCardShimmer()),
  error: (e, _) => _buildErrorState(),
  data: (rappels) => _buildList(rappels),
);
```

**Import shimmer** — `RappelCardShimmer` already exists in shimmer_loading.dart (line 94):
```dart
import 'package:vigiconso/widgets/shimmer_loading.dart';
```

---

### `lib/screens/favorites_screen.dart` (screen, CRUD) — ConsumerStatefulWidget + shimmer

**Analog:** `lib/screens/favorites_screen.dart` itself + shimmer_loading.dart.

**Same ConsumerStatefulWidget migration** as other screens.

**Current loading state** (favorites_screen.dart lines 178-179):
```dart
body: _isLoading
    ? const Center(child: CircularProgressIndicator())   // ← replace with shimmer
```

**Replace with shimmer** — use existing `RappelCardShimmer` (shimmer_loading.dart line 94):
```dart
import 'package:vigiconso/widgets/shimmer_loading.dart';
// Replace:
body: favoritesAsync.when(
  loading: () => ListView.builder(itemCount: 4, itemBuilder: (_, __) => const RappelCardShimmer()),
  error: (e, _) => _buildEmptyState(),
  data: (favorites) => favorites.isEmpty ? _buildEmptyState() : _buildGrid(favorites),
),
```

**Remove `_proxiedUrl` method** (favorites_screen.dart lines 51-54) — replace call on line 85 with `ImageUtils.proxiedUrl(rawImageUrl!)`.

**Watch favorites provider:**
```dart
final favoritesAsync = ref.watch(favoritesProvider);
```

---

## Shared Patterns

### StatefulWidget → ConsumerStatefulWidget Migration
**Source:** `lib/screens/rappel_screen.dart` (class declaration lines 9-26) + RESEARCH.md Pattern 3
**Apply to:** `home_screen.dart`, `rappel_screen.dart`, `favorites_screen.dart`
```dart
// Class declaration change:
class XxxScreen extends ConsumerStatefulWidget {
  @override
  ConsumerState<XxxScreen> createState() => _XxxScreenState();
}
class _XxxScreenState extends ConsumerState<XxxScreen> { ... }
// Add to imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
```

### Image Proxy Pattern (4 occurrences to remove)
**Source:** `lib/screens/rappel_screen.dart` lines 150-153
**Apply to:** `home_screen.dart` (line 378), `rappel_screen.dart` (line 151), `favorites_screen.dart` (line 52), `rappel_details_page.dart` (line 314)
```dart
// Remove: String _proxiedUrl(String url) { ... }
// Replace all calls with: ImageUtils.proxiedUrl(url)
// Add to each file's imports: import 'package:vigiconso/utils/image_utils.dart';
```

### Shimmer Loading Pattern
**Source:** `lib/widgets/shimmer_loading.dart` lines 94-131 (`RappelCardShimmer`)
**Apply to:** `rappel_screen.dart` (replace `_buildCardShimmer()`), `favorites_screen.dart` (replace `CircularProgressIndicator`)
```dart
// Replace inline shimmer with:
ListView.builder(
  itemCount: 6,
  itemBuilder: (_, __) => const RappelCardShimmer(),
)
```

### SharedPreferences Service Pattern
**Source:** `lib/services/search_history_service.dart` (full file — 29 lines)
**Apply to:** `favorites_service.dart` modifications
```dart
// Pattern: static methods, SharedPreferences.getInstance() per call, no instance state
import 'package:shared_preferences/shared_preferences.dart';
static Future<T> methodName() async {
  final prefs = await SharedPreferences.getInstance();
  // read/write prefs
}
```

### try/catch + timeout HTTP call
**Source:** `lib/services/rappel_service.dart` lines 79-116
**Apply to:** `contact_screen.dart` (`_sendMessage`), `barcode_scanner.dart` (`_checkProductRecall`)
```dart
try {
  final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10));
  if (response.statusCode == 200) {
    final data = jsonDecode(response.body);
    // ... process data['results'] ...
  } else {
    // fallback / error state
  }
} catch (e) {
  debugPrint('Error: $e');
  // fallback
}
```

### AsyncValue.when Error/Loading/Data states
**Source:** RESEARCH.md Pattern 3 (ConsumerStatefulWidget)
**Apply to:** All 3 migrated screens (`home_screen.dart`, `rappel_screen.dart`, `favorites_screen.dart`)
```dart
// In build():
final dataAsync = ref.watch(someProvider);
return dataAsync.when(
  loading: () => const RappelCardShimmer(),  // or HomeAlertShimmer
  error: (e, _) => _buildErrorState(e.toString()),
  data: (list) => _buildContent(list),
);
```

### Unit Test Pattern (service tests)
**Source:** `test/search_history_service_test.dart` (full file — 59 lines)
**Apply to:** All Wave 0 test files: `rappel_model_test.dart`, `image_utils_test.dart`, `date_utils_test.dart`, `favorites_race_test.dart`
```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart'; // when testing SharedPreferences

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});  // reset prefs before each test
  });

  group('ServiceName', () {
    test('description', () async {
      final result = await SomeService.someMethod();
      expect(result, expectedValue);
    });
  });
}
```

### Node.js Express Route Pattern
**Source:** `newsletter-api/index.js` lines 89-141 (`/newsletter` route)
**Apply to:** New `/contact` route in `newsletter-api/index.js`
```javascript
app.post('/route', async (req, res) => {
  // 1. Destructure + validate body
  const { field } = req.body;
  if (!field) return res.status(400).json({ message: 'Champs requis manquants.' });
  // 2. Business logic
  try {
    await transporter.sendMail({ ... });  // reuse existing transporter
    return res.status(200).json({ message: 'Succès.' });
  } catch (error) {
    console.error('Erreur:', error.message);
    return res.status(500).json({ message: 'Erreur. Réessayez.' });
  }
});
```

---

## No Analog Found

All files have analogs in the codebase. No entries.

---

## Critical Pitfalls (from RESEARCH.md — planner must include in task descriptions)

| Pitfall | Affected File | Guard |
|---------|--------------|-------|
| `reference_fiche` is null in v2 API | `rappel_details_page.dart`, `favorites_service.dart` | Use `lien_vers_la_fiche_rappel` for URL; use `id.toString()` as identity key |
| Lock re-entrancy deadlock | `favorites_service.dart` | Private helpers must NOT call `_lock.synchronized()` |
| `StateNotifierProvider` is removed in Riverpod 3.x | `rappel_provider.dart`, `favorites_provider.dart` | Use `AsyncNotifierProvider` only |
| `ProviderScope` must wrap `runApp` child, not `MaterialApp` | `main.dart` | `runApp(ProviderScope(child: RappelConsoApp(...)))` |
| `dart-define` returns `''` in `flutter test` | `main.dart` | Guard: `if (_oneSignalAppId.isNotEmpty)` before initialize |
| `rappelconso0` v1 dataset returns 404 | `barcode_scanner.dart` | Use `rappelconso-v2-gtin-trie` dataset |
| `identification_produits` is an array — no GTIN search | `barcode_scanner.dart` | Use `rappelconso-v2-gtin-trie` which has `gtin` string field |

---

## Metadata

**Analog search scope:** `lib/` (all Dart files), `newsletter-api/index.js`, `test/` (all test files)
**Files scanned:** 24 Dart + 1 JS + 6 test files
**Pattern extraction date:** 2026-06-18
