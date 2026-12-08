import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/utils/constants.dart';
import 'package:vigiconso/widgets/app_menu.dart';
import 'package:vigiconso/widgets/content_width.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/product_search_bar.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_message.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';

class RappelListScreen extends ConsumerStatefulWidget {
  final String categoryKey;
  final String categoryTitle;
  final String initialSearch;

  const RappelListScreen({
    super.key,
    required this.categoryKey,
    required this.categoryTitle,
    this.initialSearch = '',
  });

  @override
  ConsumerState<RappelListScreen> createState() => _RappelListScreenState();
}

class _RappelListScreenState extends ConsumerState<RappelListScreen>
    with TickerProviderStateMixin {
  bool _isNewestFirst = true;
  Set<String> _readIds = {};
  List<dynamic> _filteredRappels = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  int _currentPage = 0;
  static const int _pageSize = AppConstants.pageSize;
  static const EdgeInsets _listPadding = EdgeInsets.fromLTRB(
      AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.lg);

  // Contrôleur d'animation pour l'apparition staggerée des cartes
  late AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _loadReadStatus();
    if (widget.initialSearch.isNotEmpty) {
      _searchQuery = widget.initialSearch;
      _searchController.text = widget.initialSearch;
    }
    // Après le premier build : Riverpod interdit de modifier un provider avant.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadRappels();
    });
  }

  Future<void> _loadReadStatus() async {
    final ids = await ReadStatusService.getReadIds();
    if (mounted) setState(() => _readIds = ids);
  }


  Future<void> _loadRappels({bool forceRefresh = false}) async {
    await ref.read(rappelServiceProvider.notifier).refresh(
      categoryKey: widget.categoryKey,
      forceRefresh: forceRefresh,
    );
    // Les cartes sont transparentes tant que l'animation n'est pas lancée.
    if (mounted) _staggerController.forward(from: 0);
  }

  void _openProductDetails(dynamic rappel) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RappelDetailsPage(rappel: rappel),
      ),
    );
  }

  List<dynamic> get _paginatedRappels {
    final startIndex = _currentPage * _pageSize;
    final endIndex = startIndex + _pageSize;
    if (startIndex >= _filteredRappels.length) {
      return [];
    }
    return _filteredRappels.sublist(
      startIndex,
      endIndex > _filteredRappels.length ? _filteredRappels.length : endIndex,
    );
  }

  Widget _buildSortChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return AppChip(
      label: label,
      icon: icon,
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }


  /// Carte partagée, avec l'apparition en cascade propre à cette liste.
  Widget _buildRappelCard(dynamic rappel, int index) {
    final id = ReadStatusService.getRappelId(rappel);
    final delay = (index * 0.05).clamp(0.0, 0.7);
    final fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _staggerController,
        curve: Interval(delay, (delay + 0.4).clamp(0.0, 1.0), curve: Curves.easeOut),
      ),
    );
    final slideAnim = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _staggerController,
        curve: Interval(delay, (delay + 0.4).clamp(0.0, 1.0), curve: Curves.easeOut),
      ),
    );

    return FadeTransition(
      opacity: fadeAnim,
      child: SlideTransition(
        position: slideAnim,
        child: RappelCard(
          rappel: rappel,
          isRead: _readIds.contains(id),
          onTap: () {
            if (id.isNotEmpty && !_readIds.contains(id)) {
              setState(() => _readIds = {..._readIds, id});
            }
            _openProductDetails(rappel);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final rappelsAsync = ref.watch(rappelServiceProvider);
    final fromDrift = ref.watch(listFromDriftProvider);
    final isOffline = ref.watch(syncControllerProvider.select((s) => s.offline));
    // Reconnexion : recharge la catégorie courante si la liste vient du local.
    ref.listen(syncControllerProvider.select((s) => s.lastSuccessAt),
        (prev, next) {
      if (next != null && next != prev && ref.read(listFromLocalProvider)) {
        _loadRappels();
      }
    });

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.categoryTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualiser',
            onPressed: () => _loadRappels(forceRefresh: true),
          ),
          const AppMenu(),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche unifiée
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.sm),
            child: ProductSearchBar(
              controller: _searchController,
              trailing: [
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    tooltip: 'Effacer',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {
                        _searchQuery = '';
                        _currentPage = 0;
                      });
                      _loadRappels();
                    },
                  ),
                IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  tooltip: 'Rechercher',
                  onPressed: _loadRappels,
                ),
              ],
              onChanged: (value) => setState(() {
                _searchQuery = value;
                _currentPage = 0;
              }),
              onSubmitted: (_) => _loadRappels(),
            ),
          ),

          const SyncStatusBanner(),
          if (fromDrift) const OfflineLimitNotice(),

          Expanded(
            child: ContentWidth(
              // Au-dessus de when() : reste en place pendant le rechargement.
              child: PullToRefresh(
                onRefresh: () async {
                  await Future.wait([
                    ref.read(syncControllerProvider.notifier).sync(force: true),
                    _loadRappels(forceRefresh: true),
                  ]);
                },
              child: rappelsAsync.when(
              loading: () => ListView.separated(
                padding: _listPadding,
                itemCount: 6,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (_, __) => const RappelCardShimmer(),
              ),
              error: (e, _) {
                // Le détail reste dans le journal, jamais à l'écran.
                debugPrint('Liste ${widget.categoryKey} : $e');
                return StateMessage(
                  icon: Icons.wifi_off_rounded,
                  isError: true,
                  title: 'Impossible de charger les rappels',
                  message: 'Vérifiez votre connexion, puis réessayez.',
                  actionLabel: 'Réessayer',
                  actionIcon: Icons.refresh,
                  onAction: _loadRappels,
                );
              },
              data: (rappels) {
                // Apply local search filter and sort
                List<dynamic> filtered = rappels.map((r) => r.toJson()).toList();
                if (_searchQuery.isNotEmpty) {
                  final q = _searchQuery.toLowerCase();
                  filtered = filtered.where((r) {
                    final title = (r['libelle'] ?? '').toString().toLowerCase();
                    final brand = (r['marque_produit'] ?? '').toString().toLowerCase();
                    final ref2 = (r['modeles_ou_references'] ?? '').toString().toLowerCase();
                    return title.contains(q) || brand.contains(q) || ref2.contains(q);
                  }).toList();
                }
                filtered.sort((a, b) {
                  final dateA = RappelService.parseDate(a['date_publication'] ?? '') ?? DateTime(1900);
                  final dateB = RappelService.parseDate(b['date_publication'] ?? '') ?? DateTime(1900);
                  return _isNewestFirst ? dateB.compareTo(dateA) : dateA.compareTo(dateB);
                });
                _filteredRappels = filtered;
                // Un rechargement peut raccourcir la liste sous la page courante.
                final lastPage = filtered.isEmpty
                    ? 0
                    : (filtered.length - 1) ~/ _pageSize;
                if (_currentPage > lastPage) _currentPage = lastPage;
                if (filtered.isEmpty) {
                  if (fromDrift) return const OfflineEmptyState();
                  if (ref.watch(listFromLocalProvider) || isOffline) {
                    return const OfflineEmptyState(limitedTo30Days: false);
                  }
                  // La catégorie a des rappels : seule la recherche les écarte.
                  if (_searchQuery.isNotEmpty && rappels.isNotEmpty) {
                    return StateMessage(
                      icon: Icons.search_off_rounded,
                      title: 'Aucun résultat pour « $_searchQuery »',
                      message:
                          'Aucun des rappels chargés dans la catégorie « ${widget.categoryTitle} » ne correspond. D\'autres rappels peuvent exister.',
                      actionLabel: 'Effacer la recherche',
                      actionIcon: Icons.clear,
                      onAction: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                          _currentPage = 0;
                        });
                      },
                    );
                  }
                  return StateMessage(
                    icon: Icons.search_off_rounded,
                    title: 'Aucun rappel trouvé',
                    message:
                        'Aucun rappel dans la catégorie « ${widget.categoryTitle} ». Actualisez pour vérifier.',
                    actionLabel: 'Rafraîchir',
                    actionIcon: Icons.refresh,
                    onAction: () => _loadRappels(forceRefresh: true),
                  );
                }
                // Compteur + tri : défilent avec la liste, pour lui laisser
                // toute la hauteur quand le texte est agrandi.
                final header = Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                  // Pleine largeur : sans elle, spaceBetween n'aligne
                  // plus les puces à droite.
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        Text(
                          filtered.length == 1
                              ? '1 résultat'
                              : '${filtered.length} résultats',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                        Wrap(spacing: AppSpacing.sm, children: [
                          _buildSortChip(label: 'Récent', icon: Icons.arrow_downward, selected: _isNewestFirst, onTap: () { setState(() => _isNewestFirst = true); }),
                          _buildSortChip(label: 'Ancien', icon: Icons.arrow_upward, selected: !_isNewestFirst, onTap: () { setState(() => _isNewestFirst = false); }),
                        ]),
                      ],
                    ),
                  ),
                );
                final page = _paginatedRappels;
                return Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                        itemCount: page.length + 1,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppSpacing.sm),
                        itemBuilder: (_, i) => i == 0
                            ? header
                            : Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg),
                                child: _buildRappelCard(page[i - 1], i - 1),
                              ),
                      ),
                    ),
                    // Pagination
                    if (filtered.length > _pageSize)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.outlined(
                              icon: const Icon(Icons.chevron_left),
                              tooltip: 'Page précédente',
                              onPressed: _currentPage > 0
                                  ? () => setState(() { _currentPage--; _staggerController.forward(from: 0); })
                                  : null,
                            ),
                            Flexible(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                                child: Text('Page ${_currentPage + 1} / ${(filtered.length / _pageSize).ceil()}',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium),
                              ),
                            ),
                            IconButton.outlined(
                              icon: const Icon(Icons.chevron_right),
                              tooltip: 'Page suivante',
                              onPressed: (_currentPage + 1) * _pageSize < filtered.length
                                  ? () => setState(() { _currentPage++; _staggerController.forward(from: 0); })
                                  : null,
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
              ),
            ),
          ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _staggerController.dispose();
    super.dispose();
  }
}
