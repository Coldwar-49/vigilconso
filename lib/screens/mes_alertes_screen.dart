// Feed screen for ALRT-05 - displays filtered rappels from mesAlertesProvider.
// Pass rappel.toJson() to RappelDetailsPage (still uses dynamic map access).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';

class MesAlertesScreen extends ConsumerStatefulWidget {
  const MesAlertesScreen({super.key});

  @override
  ConsumerState<MesAlertesScreen> createState() => _MesAlertesScreenState();
}

class _MesAlertesScreenState extends ConsumerState<MesAlertesScreen> {
  Set<String> _readIds = {};

  @override
  void initState() {
    super.initState();
    ReadStatusService.getReadIds().then((ids) {
      if (mounted) setState(() => _readIds = {..._readIds, ...ids});
    });
  }

  Widget _buildCard(Rappel rappel) {
    final data = rappel.toJson();
    final id = ReadStatusService.getRappelId(data);
    return RappelCard(
      rappel: data,
      isRead: _readIds.contains(id),
      onTap: () {
        setState(() => _readIds = {..._readIds, id});
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RappelDetailsPage(rappel: data)),
        );
      },
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.notifications_none_outlined,
                size: 48,
                color: cs.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Aucun rappel pour vos abonnements',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              "Ajoutez des marques ou catégories depuis l'onglet Abonnements.",
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final alertesAsync = ref.watch(mesAlertesProvider);
    final content = alertesAsync.when(
      loading: () => ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: 5,
        itemBuilder: (_, __) => const RappelCardShimmer(),
      ),
      error: (e, _) => Center(child: Text('Erreur : $e')),
      data: (rappels) => rappels.isEmpty
          // Scrollable so that pull-to-refresh also works when empty.
          ? CustomScrollView(
              slivers: [
                SliverFillRemaining(child: _buildEmptyState(context)),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: rappels.length,
              itemBuilder: (_, i) => _buildCard(rappels[i]),
            ),
    );
    return PullToRefresh(
      onRefresh: () => ref.refresh(alertesRappelsProvider.future),
      child: content,
    );
  }
}
