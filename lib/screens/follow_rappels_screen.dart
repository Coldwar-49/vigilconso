import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/providers/read_status_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/widgets/content_width.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_fade.dart';
import 'package:vigiconso/widgets/state_message.dart';
import 'package:vigiconso/widgets/sync_status_banner.dart';

/// Liste des rappels d'un seul suivi (D-11) : même provider que le compteur de l'accueil.
class FollowRappelsScreen extends ConsumerWidget {
  const FollowRappelsScreen(
      {super.key, required this.follow, required this.title});

  final Follow follow;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(syncSuccessTickProvider,
        (_, __) => ref.invalidate(followRappelsProvider(follow)));
    final async = ref.watch(followRappelsProvider(follow));
    final readIds = ref.watch(readIdsProvider).value ?? const <String>{};
    final fromLocal = async.value?.fromLocal ?? false;
    // Rechargement en échec : la liste affichée est l'ancienne.
    final stale = async.hasValue && async.hasError && !async.isLoading;

    Future<void> refresh() async {
      await ref.read(syncControllerProvider.notifier).sync(force: true);
      // L'écran a pu être fermé pendant la synchro : ref n'est plus utilisable.
      if (!context.mounted) return;
      ref.invalidate(followRappelsProvider(follow));
      try {
        await ref.read(followRappelsProvider(follow).future);
      } catch (_) {
        // L'erreur est affichée par l'état du provider.
      }
    }

    final Widget content;
    // Type d'état affiché, pour le fondu.
    var state = 'data';
    // hasValue avant isLoading : un rechargement garde la liste affichée.
    if (async.hasValue) {
      final rappels = async.requireValue.rappels;
      if (rappels.isEmpty) state = fromLocal ? 'offline' : 'empty';
      content = rappels.isEmpty
          // Enfant direct de PullToRefresh : ces états défilent d'eux-mêmes.
          ? (fromLocal
              ? const OfflineEmptyState()
              : const StateMessage(
                  icon: Icons.search_off_rounded,
                  title: 'Aucun rappel trouvé pour ce suivi',
                  message: 'Tirez vers le bas pour actualiser.',
                ))
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: _listPadding,
              separatorBuilder: _separator,
              itemCount: rappels.length,
              itemBuilder: (context, i) {
                final data = rappels[i].toJson();
                final id = ReadStatusService.getRappelId(data);
                return RappelCard(
                  rappel: data,
                  isRead: readIds.contains(id),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => RappelDetailsPage(rappel: data)),
                  ),
                );
              },
            );
    } else if (async.hasError) {
      state = 'error';
      debugPrint('Rappels du suivi : ${async.error}');
      content = StateMessage(
        icon: Icons.wifi_off_rounded,
        isError: true,
        title: 'Impossible de charger les rappels',
        message: 'Vérifiez votre connexion, puis réessayez.',
        actionLabel: 'Réessayer',
        actionIcon: Icons.refresh,
        onAction: refresh,
      );
    } else {
      state = 'loading';
      content = ListView.separated(
        padding: _listPadding,
        separatorBuilder: _separator,
        itemCount: 5,
        itemBuilder: (_, __) => const RappelCardShimmer(),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Column(
        children: [
          const SyncStatusBanner(),
          if (fromLocal) const OfflineLimitNotice(),
          if (stale) const _StaleNotice(),
          Expanded(
            child: ContentWidth(
              child: PullToRefresh(
                onRefresh: refresh,
                child: StateFade(stateKey: state, child: content),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const _listPadding = EdgeInsets.fromLTRB(
      AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm);

  static Widget _separator(BuildContext context, int index) =>
      const SizedBox(height: AppSpacing.sm);
}

class _StaleNotice extends StatelessWidget {
  const _StaleNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      child: Text(
        'Liste non actualisée. Vérifiez votre connexion, puis tirez vers le bas.',
        style: theme.textTheme.bodySmall
            ?.copyWith(color: theme.colorScheme.error),
      ),
    );
  }
}
