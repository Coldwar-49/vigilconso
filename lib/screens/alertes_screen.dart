// ALRT-04 CRUD management screen + ALRT-05 feed via an inner tab bar.
// Sub-tabs: "Fil" (MesAlertesScreen) + "Abonnements" (brands + categories).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/screens/mes_alertes_screen.dart';
import 'package:vigiconso/utils/constants.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

class AlertesScreen extends ConsumerStatefulWidget {
  const AlertesScreen({super.key});

  @override
  ConsumerState<AlertesScreen> createState() => _AlertesScreenState();
}

class _AlertesScreenState extends ConsumerState<AlertesScreen>
    with SingleTickerProviderStateMixin {
  final _addBrandController = TextEditingController();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: ref.read(navigationProvider).alertesSubTab?.index ?? 0,
    );
  }

  @override
  void dispose() {
    _addBrandController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _showAddBrandDialog() {
    _addBrandController.clear();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Suivre une marque'),
        content: TextField(
          controller: _addBrandController,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Ex: Nestlé, Samsung...',
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          AppButton(
            label: 'Suivre',
            onPressed: () {
              final brand = _addBrandController.text.trim();
              if (brand.isNotEmpty) {
                ref.read(subscriptionProvider.notifier).addBrand(brand);
              }
              Navigator.pop(dialogContext);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAbonnementsTab(BuildContext context) {
    final subsAsync = ref.watch(subscriptionProvider);
    return subsAsync.when(
      loading: () => ListView.builder(
        itemCount: 4,
        itemBuilder: (_, __) => const RappelCardShimmer(),
      ),
      error: (e, _) => Center(child: Text('Erreur : $e')),
      data: (subs) => ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Marques suivies',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Ajouter une marque',
                onPressed: _showAddBrandDialog,
              ),
            ],
          ),
          if (subs.brands.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Text(
                'Aucune marque suivie.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            )
          else
            ...subs.brands.map(
              (brand) => ListTile(
                title: Text(brand),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Ne plus suivre',
                  onPressed: () {
                    ref.read(subscriptionProvider.notifier).removeBrand(brand);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Marque "$brand" retirée'),
                        duration: const Duration(seconds: 2),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ),
            ),
          const Divider(height: 32),
          Text(
            'Catégories suivies',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: AppConstants.categories.entries
                .where((e) => e.key != 'all')
                .map(
                  (e) => AppChip(
                    label: e.value,
                    selected: subs.categories.contains(e.key),
                    onSelected: (selected) {
                      final notifier = ref.read(subscriptionProvider.notifier);
                      if (selected) {
                        notifier.addCategory(e.key);
                      } else {
                        notifier.removeCategory(e.key);
                      }
                    },
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // HOME-04 : un autre écran peut demander Fil ou Abonnements.
    ref.listen(navigationProvider, (prev, next) {
      final sub = next.alertesSubTab;
      if (next.tab == kAlertesTabIndex && sub != null) {
        _tabController.animateTo(sub.index);
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertes'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Fil'),
            Tab(text: 'Abonnements'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          const MesAlertesScreen(),
          _buildAbonnementsTab(context),
        ],
      ),
    );
  }
}
