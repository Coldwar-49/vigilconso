import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/providers/rappel_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/utils/constants.dart';
import 'package:vigiconso/widgets/app_menu.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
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
  String? _errorMessage;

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
    setState(() { _errorMessage = null; });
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
    final cs = Theme.of(context).colorScheme;
    final color = selected ? cs.primary : cs.surfaceContainerHighest;
    final textColor = selected ? cs.onPrimary : cs.onSurface;
    final iconColor = selected ? cs.onPrimary : cs.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: iconColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: textColor,
              ),
            ),
          ],
        ),
      ),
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
        actions: const [AppMenu()],
      ),
      body: Column(
        children: [
          // Barre de recherche unifiée
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Rechercher un produit...',
              leading: const Icon(Icons.search),
              trailing: [
                if (_searchQuery.isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _searchQuery = '');
                      _loadRappels();
                    },
                  ),
                FilledButton(
                  onPressed: _loadRappels,
                  child: const Text('OK'),
                ),
              ],
              onChanged: (value) => setState(() => _searchQuery = value),
              onSubmitted: (_) => _loadRappels(),
            ),
          ),

          const SyncStatusBanner(),
          if (fromDrift) const OfflineLimitNotice(),

          Expanded(
            // Au-dessus de when() : reste en place pendant le rechargement.
            child: PullToRefresh(
              onRefresh: () async {
                await Future.wait([
                  ref.read(syncControllerProvider.notifier).sync(force: true),
                  _loadRappels(forceRefresh: true),
                ]);
              },
              child: rappelsAsync.when(
              loading: () => ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: 6,
                itemBuilder: (_, __) => const RappelCardShimmer(),
              ),
              error: (e, _) {
                _errorMessage = e.toString();
                return _buildErrorState();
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
                if (filtered.isEmpty) {
                  if (fromDrift) return const OfflineEmptyState();
                  if (ref.watch(listFromLocalProvider) || isOffline) {
                    return const OfflineEmptyState(limitedTo30Days: false);
                  }
                  return _buildEmptyState();
                }
                return Column(
                  children: [
                    // Compteur + tri
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${filtered.length} résultats',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: colorScheme.onSurfaceVariant),
                          ),
                          Row(children: [
                            _buildSortChip(label: 'Récent', icon: Icons.arrow_downward, selected: _isNewestFirst, onTap: () { setState(() => _isNewestFirst = true); }),
                            const SizedBox(width: 6),
                            _buildSortChip(label: 'Ancien', icon: Icons.arrow_upward, selected: !_isNewestFirst, onTap: () { setState(() => _isNewestFirst = false); }),
                          ]),
                        ],
                      ),
                    ),
                    // Liste style Google News
                    Expanded(
                      child: ListView.builder(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: _paginatedRappels.length,
                        itemBuilder: (_, i) => _buildRappelCard(_paginatedRappels[i], i),
                      ),
                    ),
                    // Pagination
                    if (filtered.length > _pageSize)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton.outlined(
                              icon: const Icon(Icons.chevron_left),
                              onPressed: _currentPage > 0
                                  ? () => setState(() { _currentPage--; _staggerController.forward(from: 0); })
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text('Page ${_currentPage + 1} / ${(filtered.length / _pageSize).ceil()}',
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            ),
                            IconButton.outlined(
                              icon: const Icon(Icons.chevron_right),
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
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _loadRappels(forceRefresh: true),
        icon: const Icon(Icons.refresh),
        label: const Text('Actualiser'),
      ),
    );
  }

  Widget _buildErrorState() {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wifi_off_rounded, size: 48, color: colorScheme.onErrorContainer),
            ),
            const SizedBox(height: 20),
            Text(
              'Impossible de charger les données',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _loadRappels,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.search_off_rounded, size: 48, color: colorScheme.onPrimaryContainer),
            ),
            const SizedBox(height: 20),
            Text(
              'Aucun rappel trouvé',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colorScheme.onSurface),
            ),
            const SizedBox(height: 8),
            Text(
              'dans la catégorie "${widget.categoryTitle}"',
              style: TextStyle(fontSize: 13, color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: _loadRappels,
              icon: const Icon(Icons.refresh),
              label: const Text('Rafraîchir'),
            ),
          ],
        ),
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
