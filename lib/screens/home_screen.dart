import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/services/alerts_notifier.dart';
import 'package:vigiconso/widgets/offline_image.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/categories_screen.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/utils/image_utils.dart';
import 'package:vigiconso/widgets/app_menu.dart';
import 'package:vigiconso/services/subscribe_to_newsletter.dart' show NotificationService;
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  late final PageController _alertPageController;
  Timer? _autoScrollTimer;
  bool _showScrollToTopButton = false;
  List<dynamic> _latestRappels = [];
  bool _isLoadingLatest = true;
  String? _latestError;
  int _newAlertsCount = 0;
  DateTime? _sessionLastSeen;
  bool _sessionLastSeenLoaded = false;
  bool _notificationsEnabled = false;
  bool _isTogglingNotification = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _alertPageController = PageController(viewportFraction: 0.5);
    _scrollController.addListener(() {
      if (_scrollController.offset > 300 && !_showScrollToTopButton) {
        setState(() => _showScrollToTopButton = true);
      } else if (_scrollController.offset <= 300 && _showScrollToTopButton) {
        setState(() => _showScrollToTopButton = false);
      }
    });
    _loadLatestRappels();
    _notificationsEnabled = NotificationService.isSubscribed();
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_alertPageController.hasClients || _latestRappels.isEmpty) return;
      final current = _alertPageController.page?.round() ?? 0;
      final next = (current + 1) % _latestRappels.length;
      _alertPageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
    });
  }

  Future<void> _loadLatestRappels() async {
    setState(() { _isLoadingLatest = true; _latestError = null; });
    try {
      final local = ref.read(localRappelStoreProvider);
      List<dynamic> results = const [];
      try {
        results = await local.latest(limit: 5);
      } catch (_) {
        results = const [];
      }
      if (results.isEmpty) {
        results = await RappelService.fetchLatestRappels(limit: 5, local: local);
      }
      if (mounted) {
        final newCount = await _countNewAlerts(results);
        await _saveLastSeenDate(results);
        final unreadCount = await ReadStatusService.getUnreadCount(results);
        newAlertsNotifier.value = unreadCount;
        setState(() {
          _latestRappels = results;
          _newAlertsCount = newCount;
          _isLoadingLatest = false;
        });
        _startAutoScroll();
      }
    } catch (e) {
      if (mounted) setState(() { _isLoadingLatest = false; _latestError = 'Impossible de charger les alertes.'; });
    }
  }

  Future<void> _forceSync() async {
    await ref.read(syncControllerProvider.notifier).sync(force: true);
    await _loadLatestRappels();
  }

  /// Compte les alertes plus récentes que la dernière visite
  Future<int> _countNewAlerts(List<dynamic> rappels) async {
    if (!_sessionLastSeenLoaded) {
      final prefs = await SharedPreferences.getInstance();
      final lastSeenStr = prefs.getString('last_seen_alert_date');
      _sessionLastSeen =
          lastSeenStr == null ? null : DateTime.tryParse(lastSeenStr);
      _sessionLastSeenLoaded = true;
    }
    final lastSeen = _sessionLastSeen;
    if (lastSeen == null) return 0;
    int count = 0;
    for (final r in rappels) {
      final dateStr = r['date_publication'] ?? '';
      final date = DateTime.tryParse(dateStr);
      if (date != null && date.isAfter(lastSeen)) count++;
    }
    return count;
  }

  /// Sauvegarde la date de la plus récente alerte vue
  Future<void> _saveLastSeenDate(List<dynamic> rappels) async {
    if (rappels.isEmpty) return;
    DateTime? newest;
    for (final r in rappels) {
      final date = DateTime.tryParse(r['date_publication'] ?? '');
      if (date != null && (newest == null || date.isAfter(newest))) newest = date;
    }
    if (newest != null) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('last_seen_alert_date', newest.toIso8601String());
    }
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _alertPageController.dispose();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _submitSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _searchController.clear();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SearchScreen(initialQuery: q)),
    );
  }

  void _scrollToTop() {
    _scrollController.animateTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
  }
  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    ref.listen(syncControllerProvider.select((s) => s.lastSuccessAt),
        (prev, next) {
      if (next != null && next != prev) _loadLatestRappels();
    });
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        actions: const [AppMenu()],
      ),
      floatingActionButton: _showScrollToTopButton
          ? FloatingActionButton(mini: true, onPressed: _scrollToTop, backgroundColor: primaryColor, child: const Icon(Icons.arrow_upward))
          : null,
      body: RefreshIndicator(
        onRefresh: _forceSync,
        child: SingleChildScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildHeader(context),
              _buildMainContent(context),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildHeader(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cs.primary, cs.secondary],
        ),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.xl, AppSpacing.md, AppSpacing.xl, AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(Icons.shield, color: cs.onPrimary, size: 28),
                const SizedBox(width: AppSpacing.md),
                Text('VigilConso', style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.bold, color: cs.onPrimary)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs),
                  decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(AppRadius.lg)),
                  child: Text('v1.1.0', style: tt.bodySmall?.copyWith(color: cs.onPrimary)),
                ),
              ]),
              const SizedBox(height: AppSpacing.sm),
              Text('Protegez-vous contre les produits rappeles', style: tt.bodyLarge?.copyWith(color: cs.onPrimary.withValues(alpha: 0.9))),
              const SizedBox(height: AppSpacing.lg),
              // Barre de recherche rapide
              TextField(
                controller: _searchController,
                onSubmitted: _submitSearch,
                textInputAction: TextInputAction.search,
                style: tt.bodyLarge,
                decoration: InputDecoration(
                  hintText: 'Rechercher un produit, une marque...',
                  hintStyle: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  prefixIcon: Icon(Icons.search, color: cs.onSurfaceVariant),
                  suffixIcon: IconButton(
                    icon: Icon(Icons.arrow_forward, color: cs.primary),
                    onPressed: () => _submitSearch(_searchController.text),
                  ),
                  filled: true,
                  fillColor: cs.surface,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: AppSpacing.lg),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.pill), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Center(
                child: AppCard(
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BarcodeScannerPage())),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.md),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.qr_code_scanner, color: cs.primary),
                    const SizedBox(width: AppSpacing.md),
                    Text('Scanner un produit', style: tt.titleMedium?.copyWith(color: cs.primary, fontWeight: FontWeight.bold)),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  Widget _buildMainContent(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildLatestAlertsSection(context),
          const SizedBox(height: AppSpacing.xxl),
          _buildCategoriesSection(context),
          const SizedBox(height: AppSpacing.xxl),
          _buildFeatureGrid(context),
          const SizedBox(height: AppSpacing.xxl),
          _buildNewsletterCard(),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildLatestAlertsSection(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SyncStatusBanner(),
        SectionHeader(
          title: 'Dernieres alertes',
          trailing: TextButton.icon(
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Rafraichir'),
            onPressed: _forceSync,
          ),
        ),
        if (_newAlertsCount > 0) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
            decoration: BoxDecoration(
              color: cs.primaryContainer,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              Icon(Icons.new_releases_outlined, color: cs.onPrimaryContainer, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  _newAlertsCount == 1
                      ? '1 nouvelle alerte depuis votre dernière visite'
                      : '$_newAlertsCount nouvelles alertes depuis votre dernière visite',
                  style: tt.labelLarge?.copyWith(color: cs.onPrimaryContainer),
                ),
              ),
            ]),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (_latestError != null)
          Center(child: Text(_latestError!, style: TextStyle(color: cs.error)))
        else if (!_isLoadingLatest && _latestRappels.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text('Aucune alerte disponible.', style: TextStyle(color: cs.onSurfaceVariant)),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cardWidth = constraints.maxWidth * 0.50;
              final imageHeight = cardWidth / 2.64;
              final cardHeight = imageHeight + 96;
              if (_isLoadingLatest) {
                return SizedBox(
                  height: cardHeight,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.zero,
                    itemCount: 5,
                    separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
                    itemBuilder: (_, __) => _AlertCardShimmer(width: cardWidth, height: cardHeight),
                  ),
                );
              }
              return SizedBox(
                height: cardHeight,
                child: PageView.builder(
                  controller: _alertPageController,
                  itemCount: _latestRappels.length,
                  itemBuilder: (_, i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                    child: _buildLatestRappelCard(_latestRappels[i], context),
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          label: 'Voir tous les rappels',
          icon: Icons.list_alt,
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RappelListScreen(categoryKey: 'all', categoryTitle: 'Tous les rappels'))),
        ),
      ],
    );
  }
  /// Extrait la première URL d'image valide depuis le champ liens_vers_les_images
  String? _extractFirstImageUrl(dynamic imagesData) {
    if (imagesData is String && imagesData.isNotEmpty) {
      final parts = imagesData.split(RegExp(r'[,;|\s]+'));
      for (final part in parts) {
        final trimmed = part.trim();
        if (trimmed.startsWith('http')) return trimmed;
      }
    } else if (imagesData is List) {
      for (final item in imagesData) {
        if (item is String && item.startsWith('http')) return item;
      }
    }
    return null;
  }

  /// Placeholder affiché quand aucune image n'est disponible
  Widget _categoryPlaceholder(String? categorie, ColorScheme cs, TextTheme tt) {
    return Container(
      color: cs.surfaceContainerHighest,
      child: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.image_not_supported_outlined, size: 22, color: cs.onSurfaceVariant),
          const SizedBox(height: AppSpacing.xxs),
          Text('Image indisponible', style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
        ]),
      ),
    );
  }

  Widget _buildLatestRappelCard(dynamic rappel, BuildContext context) {
    final title = rappel['libelle'] ?? rappel['libelle_produit'] ?? 'Produit sans nom';
    final brand = rappel['marque_produit'] ?? rappel['nom_marque'] ?? '';
    final dateStr = rappel['date_publication'] ?? '';
    final categorie = rappel['categorie_de_produit'] as String?;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    String formattedDate = '';
    bool isNew = false;
    if (dateStr.isNotEmpty) {
      try {
        final parsed = DateTime.parse(dateStr);
        formattedDate = DateFormat('dd/MM/yyyy').format(parsed);
        isNew = DateTime.now().difference(parsed).inDays <= 7;
      } catch (_) { formattedDate = dateStr; }
    }
    final rawImageUrl = _extractFirstImageUrl(rappel['liens_vers_les_images']);

    return AppCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.zero,
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RappelDetailsPage(rappel: rappel))),
      child: Column(children: [
        // Image responsive (s'adapte à la largeur de la carte)
        Stack(children: [
          AspectRatio(
            aspectRatio: 2.64,
            child: rawImageUrl != null
                ? OfflineImage(
                    ImageUtils.proxiedUrl(rawImageUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (_) => _categoryPlaceholder(categorie, cs, tt),
                  )
                : _categoryPlaceholder(categorie, cs, tt),
          ),
          if (isNew)
            const Positioned(
              top: AppSpacing.sm, right: AppSpacing.sm,
              child: AppBadge(label: 'NOUVEAU'),
            ),
        ]),
        // Description centrée
        Expanded(
          child: ClipRect(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: tt.bodyMedium?.copyWith(fontWeight: FontWeight.w700, height: 1.3),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                  if (brand.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      brand,
                      style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  if (formattedDate.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.calendar_today_outlined, size: 12, color: cs.primary),
                      const SizedBox(width: AppSpacing.xs),
                      Text(formattedDate, style: tt.labelMedium?.copyWith(color: cs.primary)),
                    ]),
                  ],
                ],
              ),
            ),
          ),
        ),
      ]),
    );
  }
  Widget _buildCategoriesSection(BuildContext context) {
    final cats = [
      {'icon': Icons.fastfood, 'title': 'Alimentation', 'key': 'alimentation'},
      {'icon': Icons.child_care, 'title': 'Bebe', 'key': 'bebe_enfant'},
      {'icon': Icons.directions_car, 'title': 'Automobile', 'key': 'automobile'},
      {'icon': Icons.devices, 'title': 'High-tech', 'key': 'equipements_communication'},
      {'icon': Icons.home, 'title': 'Maison', 'key': 'maison_habitat'},
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const SectionHeader(title: 'Explorer par categories'),
      const SizedBox(height: AppSpacing.lg),
      SizedBox(
        height: 100,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: cats.map((cat) => _buildCategoryItem(context, icon: cat['icon'] as IconData, title: cat['title'] as String, categoryKey: cat['key'] as String)).toList(),
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      AppButton(
        label: 'Toutes les categories',
        icon: Icons.category,
        expand: true,
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CategoriesScreen())),
      ),
    ]);
  }

  Widget _buildCategoryItem(BuildContext context, {required IconData icon, required String title, required String categoryKey}) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => RappelListScreen(categoryKey: categoryKey, categoryTitle: title))),
        child: Column(children: [
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: cs.primary.withValues(alpha: 0.2)),
            ),
            child: Icon(icon, size: 30, color: cs.primary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(title, style: tt.bodySmall?.copyWith(fontWeight: FontWeight.w500)),
        ]),
      ),
    );
  }
  Widget _buildFeatureGrid(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final brightness = Theme.of(context).brightness;
    final features = [
      {'icon': Icons.notifications_active, 'title': 'Alertes temps reel', 'description': 'Donnees a jour a chaque connexion.'},
      {'icon': Icons.qr_code_scanner, 'title': 'Scan produits', 'description': 'Verifiez par scan code-barres.'},
      {'icon': Icons.favorite, 'title': 'Favoris', 'description': 'Sauvegardez les rappels.'},
      {'icon': Icons.search, 'title': 'Recherche', 'description': 'Trouvez par marque ou ref.'},
    ];
    Widget featureCard(int index) {
      final f = features[index];
      final color = AppColors.accent(index, brightness);
      return Expanded(
        child: AppCard(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadius.md)),
              child: Icon(f['icon'] as IconData, size: 24, color: color),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(f['title'] as String, style: tt.labelLarge?.copyWith(fontWeight: FontWeight.bold), textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xs),
            Text(f['description'] as String, style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant, fontWeight: FontWeight.w400), textAlign: TextAlign.center),
          ]),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SectionHeader(title: 'Fonctionnalites', accentColor: cs.secondary),
      const SizedBox(height: AppSpacing.lg),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          featureCard(0),
          const SizedBox(width: AppSpacing.md),
          featureCard(1),
        ]),
      ),
      const SizedBox(height: AppSpacing.md),
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          featureCard(2),
          const SizedBox(width: AppSpacing.md),
          featureCard(3),
        ]),
      ),
    ]);
  }
  Widget _buildNewsletterCard() {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.notifications_active_outlined, color: cs.primary),
          const SizedBox(width: AppSpacing.sm),
          Text('Alertes instantanees', style: tt.titleLarge),
        ]),
        const SizedBox(height: AppSpacing.sm),
        Text(
          _notificationsEnabled
              ? 'Vous recevrez une notification des qu\'un nouveau rappel est publie.'
              : 'Activez les notifications pour etre alerte des nouveaux rappels de produits.',
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.lg),
        _notificationsEnabled
            ? AppButton(
                label: 'Desactiver les notifications',
                icon: Icons.notifications_off_outlined,
                variant: AppButtonVariant.secondary,
                expand: true,
                onPressed: _isTogglingNotification ? null : _toggleNotifications,
              )
            : AppButton(
                label: _isTogglingNotification ? 'Activation...' : 'Activer les notifications',
                icon: Icons.notifications_active,
                loading: _isTogglingNotification,
                expand: true,
                onPressed: _toggleNotifications,
              ),
      ]),
    );
  }

  Future<void> _toggleNotifications() async {
    setState(() => _isTogglingNotification = true);
    try {
      final bool enabled;
      if (_notificationsEnabled) {
        await NotificationService.unsubscribe();
        enabled = false;
      } else {
        enabled = await NotificationService.subscribe();
      }
      if (mounted) setState(() => _notificationsEnabled = enabled);
    } catch (e) {
      debugPrint('Bascule des notifications échouée : $e');
    } finally {
      if (mounted) setState(() => _isTogglingNotification = false);
    }
  }
}

/// Shimmer placeholder pour une card du carousel d'alertes
class _AlertCardShimmer extends StatefulWidget {
  final double? width;
  final double? height;
  const _AlertCardShimmer({this.width, this.height});
  @override
  State<_AlertCardShimmer> createState() => _AlertCardShimmerState();
}

class _AlertCardShimmerState extends State<_AlertCardShimmer> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => SizedBox(
        width: widget.width,
        height: widget.height,
        child: AppCard(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        child: Column(children: [
          AspectRatio(
            aspectRatio: 2.64, // comme l'image de la vraie carte
            child: Container(color: cs.primaryContainer.withValues(alpha: _anim.value)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(height: 12, width: double.infinity, decoration: BoxDecoration(color: cs.primaryContainer.withValues(alpha: _anim.value), borderRadius: BorderRadius.circular(AppRadius.sm))),
                const SizedBox(height: AppSpacing.sm),
                Container(height: 12, width: 80, decoration: BoxDecoration(color: cs.primaryContainer.withValues(alpha: _anim.value), borderRadius: BorderRadius.circular(AppRadius.sm))),
                const Spacer(),
                Container(height: 10, width: 70, decoration: BoxDecoration(color: cs.primaryContainer.withValues(alpha: _anim.value), borderRadius: BorderRadius.circular(AppRadius.sm))),
              ]),
            ),
          ),
        ]),
        ),
      ),
    );
  }
}