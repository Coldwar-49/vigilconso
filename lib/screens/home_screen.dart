import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/providers/notifications_provider.dart';
import 'package:vigiconso/providers/read_status_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/screens/barcode_scanner.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/screens/rappel_screen.dart';
import 'package:vigiconso/screens/search_screen.dart';
import 'package:vigiconso/services/alerts_notifier.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/widgets/home/categories_row.dart';
import 'package:vigiconso/widgets/home/follow_summary_section.dart';
import 'package:vigiconso/widgets/home/home_header_delegate.dart';
import 'package:vigiconso/widgets/home/latest_alert_card.dart';
import 'package:vigiconso/widgets/home/notifications_card.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_fade.dart';
import 'package:vigiconso/widgets/state_message.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';

/// Défilement à partir duquel le bouton de retour en haut apparaît.
const double _kScrollToTopThreshold = 300;

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();
  bool _showScrollToTopButton = false;
  List<Map<String, dynamic>> _latestRappels = [];
  bool _isLoadingLatest = true;
  String? _latestError;

  /// Actualisation lancée par « Rafraîchir » en cours.
  bool _refreshing = false;

  /// Seul le dernier chargement demandé met l'écran à jour.
  int _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final show = _scrollController.offset > _kScrollToTopThreshold;
      if (show != _showScrollToTopButton) {
        setState(() => _showScrollToTopButton = show);
      }
    });
    _loadLatestRappels();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadLatestRappels() async {
    final generation = ++_loadGeneration;
    bool stale() => !mounted || generation != _loadGeneration;
    setState(() {
      // Les cartes déjà affichées restent pendant l'actualisation.
      _isLoadingLatest = _latestRappels.isEmpty;
      _latestError = null;
    });
    try {
      final local = ref.read(localRappelStoreProvider);
      List<dynamic> results = const [];
      try {
        results = await local.latest(limit: 5);
      } catch (_) {
        results = const [];
      }
      if (results.isEmpty) {
        results =
            await RappelService.fetchLatestRappels(limit: 5, local: local);
      }
      // Mêmes identifiants pour compter, afficher et ouvrir la fiche.
      final normalized =
          results.map((m) => Rappel.fromJson(m).toJson()).toList();
      if (stale()) return;
      final unread = await ReadStatusService.getUnreadCount(normalized);
      if (stale()) return;
      newAlertsNotifier.value = unread;
      setState(() {
        _latestRappels = normalized;
        _isLoadingLatest = false;
      });
    } catch (e) {
      debugPrint('Dernières alertes : $e');
      if (stale()) return;
      setState(() {
        _isLoadingLatest = false;
        _latestError = 'Impossible de charger les alertes';
      });
    }
  }

  /// Tirer-pour-actualiser et « Rafraîchir ».
  Future<void> _refreshAll() async {
    await ref.read(syncControllerProvider.notifier).sync(force: true);
    if (!mounted) return;
    // Même si la synchro échoue : ces providers ne réessaient pas seuls.
    ref.invalidate(followRappelsProvider);
    if (ref.read(subscriptionProvider).hasError) {
      ref.invalidate(subscriptionProvider);
    }
    if (ref.read(readIdsProvider).hasError) {
      ref.invalidate(readIdsProvider);
    }
    await _loadLatestRappels();
  }

  Future<void> _onRefreshPressed() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      await _refreshAll();
    } catch (e) {
      // Un bouton n'attend pas ce Future : l'erreur serait non interceptée.
      debugPrint('Rafraîchir : $e');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _activateNotifications() async {
    final ok = await ref.read(notificationsProvider.notifier).toggle();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(ok
          ? 'Notifications activées. Réglage disponible dans l\'onglet Alertes.'
          : 'Notifications non activées. Vérifiez les réglages de votre appareil.'),
    ));
  }

  void _openScanner() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const BarcodeScannerPage()));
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
    if (reduceMotionOf(context)) {
      _scrollController.jumpTo(0);
      return;
    }
    _scrollController.animateTo(0,
        duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(syncControllerProvider.select((s) => s.lastSuccessAt),
        (prev, next) {
      if (next != null && next != prev) _loadLatestRappels();
    });
    final notif = ref.watch(notificationsProvider);
    final metrics = HomeHeaderMetrics.compute(
      textScaler: MediaQuery.textScalerOf(context),
      topPadding: MediaQuery.paddingOf(context).top,
    );
    Widget constrained(Widget w) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kHomeMaxContentWidth),
            child: w,
          ),
        );

    return Scaffold(
      floatingActionButton: _showScrollToTopButton
          ? FloatingActionButton(
              mini: true,
              tooltip: 'Revenir en haut',
              onPressed: _scrollToTop,
              child: const Icon(Icons.arrow_upward),
            )
          : null,
      body: PullToRefresh(
        onRefresh: _refreshAll,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: HomeHeaderDelegate(
                metrics: metrics,
                searchController: _searchController,
                onSubmitted: _submitSearch,
                onScan: _openScanner,
              ),
            ),
            const SliverToBoxAdapter(child: SyncStatusBanner()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, AppSpacing.xl),
              sliver: SliverList.list(children: [
                _KeepAlive(
                    child: constrained(const FollowSummarySection())),
                const SizedBox(height: AppSpacing.xl),
                constrained(_buildLatestSection(context)),
                const SizedBox(height: AppSpacing.xl),
                constrained(const CategoriesRow()),
                if (!notif.enabled) ...[
                  const SizedBox(height: AppSpacing.xl),
                  constrained(NotificationsCard(
                    busy: notif.busy,
                    onActivate: notif.busy ? null : _activateNotifications,
                  )),
                ],
              ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLatestSection(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final Widget body;
    // Type d'état affiché, pour le fondu.
    var state = 'data';
    if (_isLoadingLatest) {
      state = 'loading';
      body = Column(children: [
        for (var i = 0; i < 5; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          const RappelCardShimmer(),
        ],
      ]);
    } else if (_latestError != null && _latestRappels.isEmpty) {
      state = 'error';
      body = StateMessage(
        scrollable: false,
        icon: Icons.wifi_off_rounded,
        isError: true,
        title: _latestError!,
        message: 'Vérifiez votre connexion, puis réessayez.',
        actionLabel: 'Réessayer',
        actionIcon: Icons.refresh,
        actionLoading: _refreshing,
        onAction: _onRefreshPressed,
      );
    } else if (_latestRappels.isEmpty) {
      // Hors ligne, ne jamais affirmer qu'aucune alerte n'existe.
      final offline =
          ref.watch(syncControllerProvider.select((s) => s.offline));
      state = offline ? 'offline' : 'empty';
      body = offline
          ? const OfflineEmptyState(limitedTo30Days: false, scrollable: false)
          : const StateMessage(
              scrollable: false,
              icon: Icons.notifications_none_outlined,
              title: 'Aucune alerte disponible',
              message: 'Tirez vers le bas pour actualiser.',
            );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Actualisation en échec : les cartes restent, signalées comme anciennes.
          if (_latestError != null) ...[
            Text('Alertes non actualisées. Tirez vers le bas pour réessayer.',
                style: tt.bodySmall?.copyWith(color: cs.error)),
            const SizedBox(height: AppSpacing.sm),
          ],
          for (final (i, data) in _latestRappels.indexed) ...[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            LatestAlertCard(
              rappel: data,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => RappelDetailsPage(rappel: data)),
              ),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Dernières alertes',
          trailing: AppButton(
            label: 'Rafraîchir',
            icon: Icons.refresh,
            variant: AppButtonVariant.tertiary,
            loading: _refreshing,
            onPressed: _onRefreshPressed,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        StateFade(stateKey: state, child: body),
        const SizedBox(height: AppSpacing.md),
        AppButton(
          label: 'Voir tous les rappels',
          icon: Icons.list_alt,
          variant: AppButtonVariant.secondary,
          expand: true,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const RappelListScreen(
                  categoryKey: 'all', categoryTitle: 'Tous les rappels'),
            ),
          ),
        ),
      ],
    );
  }
}

/// Garde un bloc monté hors de la vue : sinon la liste le détruit et les
/// suivis sont rechargés à chaque retour en haut.
class _KeepAlive extends StatefulWidget {
  const _KeepAlive({required this.child});

  final Widget child;

  @override
  State<_KeepAlive> createState() => _KeepAliveState();
}

class _KeepAliveState extends State<_KeepAlive>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
