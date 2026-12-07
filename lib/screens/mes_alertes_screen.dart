// Feed screen for ALRT-05 - displays filtered rappels from mesAlertesProvider.
// Pass rappel.toJson() to RappelDetailsPage (still uses dynamic map access).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/read_status_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/widgets/first_launch_offline_view.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';

class MesAlertesScreen extends ConsumerStatefulWidget {
  const MesAlertesScreen({super.key});

  @override
  ConsumerState<MesAlertesScreen> createState() => _MesAlertesScreenState();
}

class _MesAlertesScreenState extends ConsumerState<MesAlertesScreen> {
  // Marquage immédiat au toucher, avant la mise à jour de readIdsProvider.
  Set<String> _tappedIds = {};

  Widget _buildCard(Rappel rappel, Set<String> readIds) {
    final data = rappel.toJson();
    final id = ReadStatusService.getRappelId(data);
    return RappelCard(
      rappel: data,
      isRead: readIds.contains(id) || _tappedIds.contains(id),
      onTap: () {
        setState(() => _tappedIds = {..._tappedIds, id});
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
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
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
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Aucun rappel pour vos abonnements',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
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
    final status = ref.watch(syncControllerProvider);
    final fromLocal = ref.watch(filFromLocalProvider);
    final readIds = ref.watch(readIdsProvider).value ?? const <String>{};

    // Un Fil réussi après une sync : recharge depuis le réseau.
    ref.listen(syncControllerProvider.select((s) => s.lastSuccessAt), (p, n) {
      if (n != null && n != p) ref.invalidate(alertesRappelsProvider);
    });
    // D-14 : la source du Fil pilote le bandeau unique.
    ref.listen(filFromLocalProvider, (p, n) {
      final c = ref.read(syncControllerProvider.notifier);
      if (n) {
        c.reportRequestFailure();
      } else {
        c.reportRequestSuccess();
      }
    });

    // D-08 : seul le Fil est bloqué ; l'onglet Abonnements reste utilisable.
    if (status.needsFirstSync) {
      return FirstLaunchOfflineView(
        onRetry: () =>
            ref.read(syncControllerProvider.notifier).sync(force: true),
        retrying: status.phase == SyncPhase.syncing,
      );
    }

    final alertesAsync = ref.watch(mesAlertesProvider);
    final content = alertesAsync.when(
      loading: () => ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        itemCount: 5,
        itemBuilder: (_, __) => const RappelCardShimmer(),
      ),
      error: (e, _) => Center(child: Text('Erreur : $e')),
      data: (rappels) => rappels.isEmpty
          // Scrollable so that pull-to-refresh also works when empty.
          ? CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  child: fromLocal
                      ? const OfflineEmptyState()
                      : _buildEmptyState(context),
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              itemCount: rappels.length,
              itemBuilder: (_, i) => _buildCard(rappels[i], readIds),
            ),
    );
    return Column(
      children: [
        const SyncStatusBanner(),
        if (fromLocal) const OfflineLimitNotice(),
        Expanded(
          child: PullToRefresh(
            onRefresh: () async {
              await Future.wait([
                ref.read(syncControllerProvider.notifier).sync(force: true),
                ref.refresh(alertesRappelsProvider.future),
              ]);
            },
            child: content,
          ),
        ),
      ],
    );
  }
}
