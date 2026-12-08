// Feed screen for ALRT-05 - displays filtered rappels from mesAlertesProvider.
// Pass rappel.toJson() to RappelDetailsPage (still uses dynamic map access).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/models/rappel.dart';
import 'package:vigiconso/models/sync_status.dart';
import 'package:vigiconso/providers/mes_alertes_provider.dart';
import 'package:vigiconso/providers/read_status_provider.dart';
import 'package:vigiconso/providers/subscription_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/widgets/content_width.dart';
import 'package:vigiconso/widgets/first_launch_offline_view.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_fade.dart';
import 'package:vigiconso/widgets/state_message.dart';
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

  static const _listPadding = EdgeInsets.fromLTRB(
      AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm);

  static Widget _separator(BuildContext context, int index) =>
      const SizedBox(height: AppSpacing.sm);

  void _retry() {
    // Le Fil attend les abonnements : leur erreur survivrait au rechargement.
    if (ref.read(subscriptionProvider).hasError) {
      ref.invalidate(subscriptionProvider);
    }
    ref.invalidate(alertesRappelsProvider);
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
    final (state, content) = alertesAsync.when<(String, Widget)>(
      loading: () => ('loading', ListView.separated(
        padding: _listPadding,
        separatorBuilder: _separator,
        itemCount: 5,
        itemBuilder: (_, __) => const RappelCardShimmer(),
      )),
      error: (e, _) {
        debugPrint('Fil : $e');
        return ('error', StateMessage(
          icon: Icons.wifi_off_rounded,
          isError: true,
          title: 'Impossible de charger les rappels',
          message: 'Vérifiez votre connexion, puis réessayez.',
          actionLabel: 'Réessayer',
          actionIcon: Icons.refresh,
          onAction: _retry,
        ));
      },
      data: (rappels) => rappels.isEmpty
          // Enfant direct de PullToRefresh : ces états défilent d'eux-mêmes.
          ? (fromLocal
              ? ('offline', const OfflineEmptyState())
              : ('empty', const StateMessage(
                  icon: Icons.notifications_none_outlined,
                  title: 'Aucun rappel pour vos abonnements',
                  message:
                      "Ajoutez des marques ou catégories depuis l'onglet Abonnements.",
                )))
          : ('data', ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: _listPadding,
              separatorBuilder: _separator,
              itemCount: rappels.length,
              itemBuilder: (_, i) => _buildCard(rappels[i], readIds),
            )),
    );
    return Column(
      children: [
        const SyncStatusBanner(),
        if (fromLocal) const OfflineLimitNotice(),
        Expanded(
          child: ContentWidth(
            child: PullToRefresh(
              onRefresh: () async {
                try {
                  await Future.wait([
                    ref.read(syncControllerProvider.notifier).sync(force: true),
                    ref.refresh(alertesRappelsProvider.future),
                  ]);
                } catch (e) {
                  // L'état d'erreur du provider s'affiche déjà à l'écran.
                  debugPrint('Actualisation du Fil : $e');
                }
              },
              child: StateFade(stateKey: state, child: content),
            ),
          ),
        ),
      ],
    );
  }
}
