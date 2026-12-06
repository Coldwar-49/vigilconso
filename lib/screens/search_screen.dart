import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/rappel_service.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/services/search_history_service.dart';
import 'package:vigiconso/data/local_rappel_store.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/widgets/filter_panel.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';

class SearchScreen extends ConsumerStatefulWidget {
  final String initialQuery;
  const SearchScreen({super.key, this.initialQuery = ''});

  // ── Méthodes statiques publiques (accessibles depuis les tests) ───────────

  /// Filtre client-side par niveau de risque (OR logic).
  /// riskLevels: {'grave', 'modéré', 'faible'} — vide = pas de filtre.
  static List<dynamic> applyRiskFilter(
      Set<String> riskLevels, List<dynamic> results) {
    if (riskLevels.isEmpty) return results;
    return results.where((r) {
      final risque = (r['risques_encourus'] ?? '').toString().toLowerCase();
      for (final level in riskLevels) {
        if (level == 'grave' &&
            (risque.contains('grave') ||
                risque.contains('sérieux') ||
                risque.contains('serieux') ||
                risque.contains('élevé') ||
                risque.contains('eleve'))) {
          return true;
        }
        if (level == 'modéré' &&
            (risque.contains('modéré') ||
                risque.contains('moderé') ||
                risque.contains('moyen'))) {
          return true;
        }
        if (level == 'faible' &&
            (risque.contains('faible') ||
                risque.contains('bénin') ||
                risque.contains('benin'))) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  /// Filtre client-side par marque (case-insensitive contains sur marque_produit).
  static List<dynamic> applyBrandFilter(
      String keyword, List<dynamic> results) {
    if (keyword.isEmpty) return results;
    final kw = keyword.toLowerCase();
    return results.where((r) {
      final brand =
          (r['marque_produit'] ?? r['nom_marque'] ?? '').toString().toLowerCase();
      return brand.contains(kw);
    }).toList();
  }

  /// Filtre client-side par statut lu/non-lu.
  /// readFilter: 'all' = pas de filtre, 'unread' = non lus, 'read' = lus.
  /// readIds: Set des IDs de rappels déjà lus.
  static List<dynamic> applyReadFilter(
      String readFilter, List<dynamic> results, Set<String> readIds) {
    if (readFilter == 'all') return results;
    return results.where((r) {
      final id = r['reference_fiche']?.toString() ??
          r['libelle']?.toString() ??
          r['numero_fiche']?.toString() ??
          '';
      final isRead = id.isNotEmpty && readIds.contains(id);
      return readFilter == 'unread' ? !isRead : isRead;
    }).toList();
  }

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isLoading = false;
  bool _hasSearched = false;
  // D-05 : résultats servis par l'instantané local (30 jours) / cache SP hors ligne
  bool _resultsFromLocal = false;
  bool _resultsOfflineOther = false;
  String? _errorMessage;
  List<dynamic> _allResults = [];
  List<dynamic> _filteredResults = [];
  bool _isNewestFirst = true;
  late AnimationController _staggerController;

  // ── Filtres ───────────────────────────────────────────────────────────────
  static const String _activeFiltersKey = 'active_filters';
  FilterState _activeFilters = FilterState.empty;
  // ignore: prefer_final_fields — Plan 4 reassigns via setState(() => _readIds = ids)
  Set<String> _readIds = {};

  // ── Historique + autocomplétion ───────────────────────────────────────────
  Timer? _debounce;
  List<String> _suggestions = [];
  bool _isFetchingSuggestions = false;
  List<String> _searchHistory = [];
  bool _showingHistory = false;
  bool _confirmingClearHistory = false;
  Timer? _clearConfirmTimer;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _loadPersistedFilters();
    _loadHistory();
    _searchFocusNode.addListener(() {
      if (_searchFocusNode.hasFocus && _searchController.text.isEmpty) {
        setState(() => _showingHistory = true);
      }
    });
    if (widget.initialQuery.isNotEmpty) {
      _searchController.text = widget.initialQuery;
      _performSearch(widget.initialQuery);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _clearConfirmTimer?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    _staggerController.dispose();
    super.dispose();
  }

  // ── Persistance filtres ───────────────────────────────────────────────────

  Future<void> _loadPersistedFilters() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_activeFiltersKey);
    if (raw != null && mounted) {
      try {
        final json = jsonDecode(raw) as Map<String, dynamic>;
        setState(() => _activeFilters = FilterState.fromJson(json));
      } catch (_) {
        // Filtre corrompu — ignorer et repartir avec l'état vide (T-1-13)
      }
    }
  }

  Future<void> _loadReadStatus() async {
    final ids = await ReadStatusService.getReadIds();
    if (mounted) setState(() => _readIds = ids);
  }

  Future<void> _loadHistory() async {
    final history = await SearchHistoryService.getHistory();
    if (mounted) setState(() => _searchHistory = history);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.length < 2) {
      setState(() {
        _suggestions = [];
        _showingHistory = value.isEmpty;
      });
      return;
    }
    setState(() => _showingHistory = false);
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _fetchSuggestions(value);
    });
  }

  Future<void> _fetchSuggestions(String prefix) async {
    setState(() => _isFetchingSuggestions = true);
    final results = await RappelService.fetchSuggestions(
      prefix,
      local: ref.read(localRappelStoreProvider),
    );
    if (!mounted) return;
    setState(() {
      _suggestions = results;
      _isFetchingSuggestions = false;
    });
  }

  /// Appel unique (réseau d'abord, repli local) pour les deux flux de recherche.
  /// Met à jour l'état de sync : échec / repli local -> hors ligne ;
  /// vrai HTTP 200 -> en ligne ; cache SP frais (aucune requête) -> inchangé.
  Future<Map<String, dynamic>> _fetchResults(String query) async {
    final result = await RappelService.fetchRappels(
      categoryKey: 'all',
      searchQuery: query,
      dateFrom: _activeFilters.apiDateFrom,
      dateTo: _activeFilters.apiDateTo,
      newestFirst: _isNewestFirst,
      local: ref.read(localRappelStoreProvider),
    );
    if (!mounted) return result;
    final fromLocal = result['fromLocal'] == true;
    final failed = result.containsKey('error') ||
        result['apiError'] == true ||
        fromLocal;
    final controller = ref.read(syncControllerProvider.notifier);
    if (failed) {
      controller.reportRequestFailure();
    } else if (result['fromCache'] != true) {
      controller.reportRequestSuccess();
    }
    _resultsFromLocal = fromLocal;
    _resultsOfflineOther = !fromLocal && result['apiError'] == true;
    return result;
  }

  /// Applique un résultat de recherche (filtres client-side puis affichage).
  void _showResults(Map<String, dynamic> result) {
    if (result.containsKey('error')) {
      setState(() {
        _isLoading = false;
        _errorMessage = result['error'];
      });
      return;
    }
    var results = List<dynamic>.from(result['results'] ?? []);
    results = SearchScreen.applyRiskFilter(_activeFilters.riskLevels, results);
    results = SearchScreen.applyBrandFilter(_activeFilters.brandKeyword, results);
    results =
        SearchScreen.applyReadFilter(_activeFilters.readFilter, results, _readIds);
    setState(() {
      _allResults = List<dynamic>.from(result['results'] ?? []);
      _filteredResults = results;
      _hasSearched = true;
      _isLoading = false;
    });
    _staggerController.forward(from: 0);
    _loadReadStatus();
  }

  Future<void> _applyFiltersAndSearch() async {
    final query = _searchController.text.trim().replaceAll('"', '');
    if (query.isEmpty && !_activeFilters.hasActiveFilters) return;

    // Persister les filtres actifs (per CONTEXT.md locked decision)
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_activeFiltersKey, jsonEncode(_activeFilters.toJson()));

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _hasSearched = true;
    });
    try {
      final result = await _fetchResults(query);
      if (!mounted) return;
      _showResults(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Impossible de charger les résultats. Vérifiez votre connexion et réessayez.';
      });
    }
  }

  // ── Panel de filtres ──────────────────────────────────────────────────────

  void _openFilterPanel() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilterPanel(
        initialState: _activeFilters,
        onApply: (newState) {
          setState(() => _activeFilters = newState);
          _applyFiltersAndSearch();
        },
        onReset: () async {
          setState(() => _activeFilters = FilterState.empty);
          final prefs = await SharedPreferences.getInstance();
          await prefs.remove(_activeFiltersKey);
          if (_searchController.text.isNotEmpty) {
            _performSearch(_searchController.text);
          }
        },
      ),
    );
  }

  // ── Recherche principale ──────────────────────────────────────────────────

  Future<void> _performSearch(String query) async {
    final q = query.trim().replaceAll('"', ''); // sanitize avant injection URL (T-1-01)
    if (q.isEmpty) return;

    await SearchHistoryService.addToHistory(q);
    _loadHistory();
    setState(() {
      _suggestions = [];
      _showingHistory = false;
      _isLoading = true;
      _errorMessage = null;
      _hasSearched = true;
    });
    try {
      final result = await _fetchResults(q);
      if (!mounted) return;
      _showResults(result);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage =
            'Impossible de charger les résultats. Vérifiez votre connexion et réessayez.';
      });
    }
  }

  void _toggleSort() {
    setState(() {
      _isNewestFirst = !_isNewestFirst;
      _filteredResults.sort((a, b) {
        final da =
            RappelService.parseDate(a['date_publication'] ?? '') ?? DateTime(1900);
        final db =
            RappelService.parseDate(b['date_publication'] ?? '') ?? DateTime(1900);
        return _isNewestFirst ? db.compareTo(da) : da.compareTo(db);
      });
    });
  }

  void _openDetails(dynamic rappel) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => RappelDetailsPage(rappel: rappel)),
    );
  }

  // ── Chips actifs ──────────────────────────────────────────────────────────

  List<Widget> _buildActiveFilterChips() {
    final chips = <Widget>[];

    for (final level in _activeFilters.riskLevels) {
      final label = level == 'grave'
          ? 'Grave'
          : level == 'modéré'
              ? 'Modéré'
              : 'Faible';
      chips.add(_activeChip(label, onRemove: () {
        final newLevels = Set<String>.from(_activeFilters.riskLevels)
          ..remove(level);
        setState(() => _activeFilters = _activeFilters.copyWith(riskLevels: newLevels));
        _applyFiltersAndSearch();
      }));
    }

    if (_activeFilters.customDateRange != null) {
      final r = _activeFilters.customDateRange!;
      final label =
          '${r.start.day.toString().padLeft(2, '0')}/${r.start.month.toString().padLeft(2, '0')} – '
          '${r.end.day.toString().padLeft(2, '0')}/${r.end.month.toString().padLeft(2, '0')}';
      chips.add(_activeChip(label, onRemove: () {
        setState(() => _activeFilters =
            _activeFilters.copyWith(clearCustomDateRange: true));
        _applyFiltersAndSearch();
      }));
    } else if (_activeFilters.dateDays != null) {
      chips.add(_activeChip('${_activeFilters.dateDays} jours', onRemove: () {
        setState(() =>
            _activeFilters = _activeFilters.copyWith(clearDateDays: true));
        _applyFiltersAndSearch();
      }));
    }

    if (_activeFilters.brandKeyword.isNotEmpty) {
      chips.add(_activeChip(_activeFilters.brandKeyword, onRemove: () {
        setState(() =>
            _activeFilters = _activeFilters.copyWith(brandKeyword: ''));
        _applyFiltersAndSearch();
      }));
    }

    if (_activeFilters.readFilter != 'all') {
      final label =
          _activeFilters.readFilter == 'unread' ? 'Non lus' : 'Lus';
      chips.add(_activeChip(label, onRemove: () {
        setState(() =>
            _activeFilters = _activeFilters.copyWith(readFilter: 'all'));
        _applyFiltersAndSearch();
      }));
    }

    return chips;
  }

  Widget _activeChip(String label, {required VoidCallback onRemove}) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: AppChip(label: label, onDeleted: onRemove),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────

  Widget _buildSortChip({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return AppChip(
        label: label, icon: icon, selected: selected, onSelected: (_) => onTap());
  }

  /// Carte de résultat : composant partagé RappelCard (DSGN-04, D-03).
  Widget _buildRappelCard(dynamic rappel, int index) {
    final id = ReadStatusService.getRappelId(rappel);
    final isRead = _readIds.contains(id);

    final delay = (index * 0.05).clamp(0.0, 0.7);
    final fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _staggerController,
        curve: Interval(
          delay,
          (delay + 0.4).clamp(0.0, 1.0),
          curve: Curves.easeOut,
        ),
      ),
    );
    final slideAnim =
        Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _staggerController,
        curve: Interval(
          delay,
          (delay + 0.4).clamp(0.0, 1.0),
          curve: Curves.easeOut,
        ),
      ),
    );

    return FadeTransition(
      opacity: fadeAnim,
      child: SlideTransition(
        position: slideAnim,
        child: RappelCard(
          rappel: rappel,
          isRead: isRead,
          onTap: () {
            if (id.isNotEmpty && !_readIds.contains(id)) {
              setState(() => _readIds = {..._readIds, id});
            }
            _openDetails(rappel);
          },
        ),
      ),
    );
  }

  Widget _buildCardShimmer() {
    final cs = Theme.of(context).colorScheme;
    final shimmerColor = cs.primaryContainer.withValues(alpha: 0.35);
    final barRadius = BorderRadius.circular(AppRadius.xs);
    return AppCard(
      margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 10,
                  width: 70,
                  decoration:
                      BoxDecoration(color: shimmerColor, borderRadius: barRadius),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  height: 14,
                  decoration:
                      BoxDecoration(color: shimmerColor, borderRadius: barRadius),
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  height: 14,
                  width: 200,
                  decoration:
                      BoxDecoration(color: shimmerColor, borderRadius: barRadius),
                ),
                const SizedBox(height: AppSpacing.md),
                Container(
                  height: 10,
                  width: 120,
                  decoration:
                      BoxDecoration(color: shimmerColor, borderRadius: barRadius),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Container(width: 90, height: 90, color: shimmerColor),
          ),
        ],
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: SearchBar(
          controller: _searchController,
          focusNode: _searchFocusNode,
          hintText: 'Rechercher un produit, une marque...',
          leading: const Icon(Icons.search),
          trailing: [
            if (_searchController.text.isNotEmpty)
              IconButton(
                icon: const Icon(Icons.clear),
                tooltip: 'Effacer',
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _allResults = [];
                    _filteredResults = [];
                    _hasSearched = false;
                  });
                },
              ),
            // Bouton filtres avec badge point bleu si filtres actifs
            Stack(children: [
              IconButton(
                icon: const Icon(Icons.tune),
                tooltip: 'Filtres',
                onPressed: _openFilterPanel,
              ),
              if (_activeFilters.hasActiveFilters)
                Positioned(
                  right: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ]),
          ],
          onChanged: (value) {
            setState(() {}); // rebuild pour clear button
            _onSearchChanged(value);
          },
          onSubmitted: _performSearch,
        ),
        automaticallyImplyLeading: true,
      ),
      body: _buildBody(cs),
    );
  }

  Widget _buildBody(ColorScheme cs) {
    final mainContent = Column(
      children: [
        const SyncStatusBanner(),
        Expanded(child: _resolveMainContent(cs)),
      ],
    );
    if (_suggestions.isEmpty && !_isFetchingSuggestions) return mainContent;

    return Stack(children: [
      mainContent,
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: Material(
          elevation: 4,
          color: cs.surface,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 320),
            child: _isFetchingSuggestions
                ? const LinearProgressIndicator()
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: _suggestions.length,
                    itemBuilder: (_, i) => ListTile(
                      leading: const Icon(Icons.search),
                      title: Text(_suggestions[i],
                          style: Theme.of(context).textTheme.bodyMedium),
                      onTap: () {
                        _searchController.text = _suggestions[i];
                        _performSearch(_suggestions[i]);
                        setState(() => _suggestions = []);
                      },
                    ),
                  ),
          ),
        ),
      ),
    ]);
  }

  Widget _resolveMainContent(ColorScheme cs) {
    if (_isLoading) return _buildShimmerList();
    if (_errorMessage != null) return _buildErrorState(cs);
    if (!_hasSearched || _showingHistory) return _buildIdleState(cs);
    if (_filteredResults.isEmpty) {
      // B4 : hors ligne, ne jamais affirmer « Aucun rappel ne correspond ».
      if (_resultsFromLocal) return const OfflineEmptyState();
      if (_resultsOfflineOther || ref.watch(syncControllerProvider).offline) {
        return const OfflineEmptyState(limitedTo30Days: false);
      }
      return _buildEmptyState(cs);
    }
    return _buildResultsList(cs);
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: 6,
      itemBuilder: (_, __) => _buildCardShimmer(),
    );
  }

  Widget _buildIdleState(ColorScheme cs) {
    final tt = Theme.of(context).textTheme;
    if (_searchHistory.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.history, size: 48, color: cs.onSurfaceVariant.withValues(alpha: 0.4)),
            const SizedBox(height: AppSpacing.lg),
            Text('Aucune recherche récente',
                style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xs),
            Text('Vos recherches apparaîtront ici.',
                style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.7)),
                textAlign: TextAlign.center),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.md, AppSpacing.sm, AppSpacing.xs),
          child: Row(children: [
            Icon(Icons.history, size: 16, color: cs.onSurfaceVariant),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
                child: Text('Recherches récentes',
                    style: tt.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w500))),
            _confirmingClearHistory
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    TextButton(
                      onPressed: () async {
                        _clearConfirmTimer?.cancel();
                        await SearchHistoryService.clearHistory();
                        if (mounted) {
                          setState(() {
                            _searchHistory = [];
                            _confirmingClearHistory = false;
                          });
                        }
                      },
                      child: Text('Confirmer ?',
                          style: tt.bodySmall?.copyWith(color: cs.error)),
                    ),
                    TextButton(
                      onPressed: () {
                        _clearConfirmTimer?.cancel();
                        setState(() => _confirmingClearHistory = false);
                      },
                      child: Text('Annuler', style: tt.bodySmall),
                    ),
                  ])
                : TextButton(
                    onPressed: () {
                      setState(() => _confirmingClearHistory = true);
                      _clearConfirmTimer = Timer(const Duration(seconds: 3), () {
                        if (mounted) setState(() => _confirmingClearHistory = false);
                      });
                    },
                    child: Text("Effacer l'historique",
                        style: tt.bodySmall),
                  ),
          ]),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _searchHistory.length,
            itemBuilder: (_, i) {
              final query = _searchHistory[i];
              return ListTile(
                leading: Icon(Icons.history, color: cs.onSurfaceVariant),
                title: Text(query, style: tt.bodyLarge),
                trailing: IconButton(
                  icon: Icon(Icons.north_west, size: 16, color: cs.onSurfaceVariant),
                  tooltip: 'Copier dans la recherche',
                  onPressed: () {
                    _searchController.text = query;
                    _searchController.selection = TextSelection.fromPosition(
                        TextPosition(offset: query.length));
                    setState(() {});
                  },
                ),
                onTap: () => _performSearch(query),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ColorScheme cs) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: cs.onSurfaceVariant.withValues(alpha: 0.4),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Aucun résultat',
              style: tt.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Aucun rappel ne correspond à votre recherche. Essayez d\'autres mots-clés ou supprimez des filtres.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(ColorScheme cs) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.wifi_off,
              size: 64,
              color: cs.error.withValues(alpha: 0.6),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Impossible de charger les résultats. Vérifiez votre connexion et réessayez.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              label: 'Réessayer',
              icon: Icons.refresh,
              onPressed: () => _performSearch(_searchController.text),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsList(ColorScheme cs) {
    final count = _filteredResults.length;
    final total = _allResults.length;
    final tt = Theme.of(context).textTheme;
    final label = count == total
        ? (count == 1 ? '1 résultat' : '$count résultats')
        : '$count / $total résultats';
    return Column(
      children: [
        if (_resultsFromLocal) const OfflineLimitNotice(),
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.xs),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: tt.labelLarge?.copyWith(color: cs.onSurfaceVariant),
              ),
              Row(
                children: [
                  _buildSortChip(
                    label: 'Récent',
                    icon: Icons.arrow_downward,
                    selected: _isNewestFirst,
                    onTap: () {
                      if (!_isNewestFirst) _toggleSort();
                    },
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  _buildSortChip(
                    label: 'Ancien',
                    icon: Icons.arrow_upward,
                    selected: !_isNewestFirst,
                    onTap: () {
                      if (_isNewestFirst) _toggleSort();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        // Chips actifs sous la SearchBar (si filtres actifs)
        if (_activeFilters.hasActiveFilters)
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: _buildActiveFilterChips()),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxxl),
            itemCount: _filteredResults.length,
            itemBuilder: (_, i) => _buildRappelCard(_filteredResults[i], i),
          ),
        ),
      ],
    );
  }
}
