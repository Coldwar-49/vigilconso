// ALRT-04 CRUD management screen + ALRT-05 feed via an inner tab bar.
// Sub-tabs: "Fil" (MesAlertesScreen) + "Abonnements" (brands + categories).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/subscriptions.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/providers/notifications_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/screens/mes_alertes_screen.dart';
import 'package:vigiconso/utils/constants.dart';
import 'package:vigiconso/widgets/content_width.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_fade.dart';
import 'package:vigiconso/widgets/state_message.dart';

class AlertesScreen extends ConsumerStatefulWidget {
  const AlertesScreen({super.key});

  @override
  ConsumerState<AlertesScreen> createState() => _AlertesScreenState();
}

class _AlertesScreenState extends ConsumerState<AlertesScreen>
    with
        TickerProviderStateMixin,
        WidgetsBindingObserver,
        ReduceMotionObserver {
  final _addBrandController = TextEditingController();
  TabController? _tabController;
  bool? _reduceMotion;

  // La durée d'un TabController est fixée à sa création : il est recréé, sur le
  // même onglet, quand le réglage d'animation change.
  @override
  void applyMotionSetting() {
    final reduce = reduceMotionOf(context);
    if (reduce == _reduceMotion) return;
    _reduceMotion = reduce;
    final previous = _tabController;
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: previous?.index ??
          ref.read(navigationProvider).alertesSubTab?.index ??
          0,
      animationDuration: reduce ? Duration.zero : null,
    );
    previous?.dispose();
  }

  @override
  void dispose() {
    _addBrandController.dispose();
    _tabController?.dispose();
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
            hintText: 'Ex : Nestlé, Samsung…',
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

  Future<void> _toggleNotifications() async {
    final wasEnabled = ref.read(notificationsProvider).enabled;
    final ok = await ref.read(notificationsProvider.notifier).toggle();
    if (!mounted || ok) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(wasEnabled
            ? 'Notifications non désactivées. Réessayez.'
            : 'Notifications non activées. Vérifiez les réglages de votre appareil.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildAbonnementsTab(BuildContext context) {
    final subsAsync = ref.watch(subscriptionProvider);
    final notif = ref.watch(notificationsProvider);

    // Les données priment sur le rechargement, puis l'erreur (pas de `when`).
    final List<Widget> content;
    // Type d'état affiché, pour le fondu.
    var state = 'data';
    if (subsAsync.hasValue) {
      content = _buildSubscriptions(context, subsAsync.requireValue);
    } else if (subsAsync.hasError) {
      state = 'error';
      debugPrint('Abonnements illisibles : ${subsAsync.error}');
      content = [
        StateMessage(
          scrollable: false,
          icon: Icons.error_outline,
          isError: true,
          title: 'Impossible de lire vos abonnements',
          actionLabel: 'Réessayer',
          actionIcon: Icons.refresh,
          onAction: () => ref.invalidate(subscriptionProvider),
        ),
      ];
    } else {
      state = 'loading';
      content = [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          const RappelCardShimmer(),
        ],
      ];
    }

    return ContentWidth(
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          // Toujours en tête : ne dépend pas de la lecture des abonnements.
          AppCard(
            margin: EdgeInsets.zero,
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const Text('Notifications des rappels'),
              subtitle: const Text('Être alerté des nouveaux rappels'),
              value: notif.enabled,
              onChanged: notif.busy ? null : (_) => _toggleNotifications(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          StateFade(
            stateKey: state,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: content,
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSubscriptions(BuildContext context, Subscriptions subs) {
    return [
      AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          // Pleine largeur : l'action de l'en-tête reste à droite.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeader(
              title: 'Marques suivies',
              compact: true,
              trailing: IconButton(
                icon: const Icon(Icons.add),
                tooltip: 'Ajouter une marque',
                onPressed: _showAddBrandDialog,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (subs.brands.isEmpty)
              Text(
                'Aucune marque suivie.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              )
            else
              for (final (i, brand) in subs.brands.indexed) ...[
                if (i > 0) const Divider(height: 1),
                _buildBrandTile(context, brand),
              ],
          ],
        ),
      ),
      const SizedBox(height: AppSpacing.lg),
      AppCard(
        margin: EdgeInsets.zero,
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionHeader(title: 'Catégories suivies', compact: true),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: AppConstants.categories.entries
                  .where((e) => e.key != 'all')
                  .map(
                    (e) => AppChip(
                      label: e.value,
                      selected: subs.categories.contains(e.key),
                      onSelected: (selected) {
                        final notifier =
                            ref.read(subscriptionProvider.notifier);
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
      ),
    ];
  }

  Widget _buildBrandTile(BuildContext context, String brand) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    // HOME-04 : un autre écran peut demander Fil ou Abonnements.
    ref.listen(navigationProvider, (prev, next) {
      final sub = next.alertesSubTab;
      if (next.tab == kAlertesTabIndex && sub != null) {
        _tabController?.animateTo(sub.index);
      }
    });
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alertes'),
        bottom: TabBar(
          controller: _tabController,
          // Texte très agrandi : à parts égales, « Abonnements » est rogné.
          isScrollable: largeTextOf(context),
          tabAlignment: largeTextOf(context) ? TabAlignment.center : null,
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
