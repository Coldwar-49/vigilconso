import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/providers/read_status_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/screens/rappel_details_page.dart';
import 'package:vigiconso/services/read_status_service.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/pull_to_refresh.dart';
import 'package:vigiconso/widgets/rappel_card.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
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
    // hasValue avant isLoading : un rechargement garde la liste affichée.
    if (async.hasValue) {
      final rappels = async.requireValue.rappels;
      content = rappels.isEmpty
          ? _scrollable(
              fromLocal ? const OfflineEmptyState() : const _EmptyFollow())
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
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
      debugPrint('Rappels du suivi : ${async.error}');
      content = _scrollable(
        const Center(
          child: Padding(
            padding: EdgeInsets.all(AppSpacing.xxl),
            child: Text(
              'Impossible de charger les rappels. Vérifiez votre connexion, puis tirez vers le bas.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    } else {
      content = ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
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
          Expanded(child: PullToRefresh(onRefresh: refresh, child: content)),
        ],
      ),
    );
  }

  /// Défilable pour que le tirer-pour-actualiser marche sans liste.
  static Widget _scrollable(Widget child) =>
      CustomScrollView(slivers: [SliverFillRemaining(child: child)]);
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

class _EmptyFollow extends StatelessWidget {
  const _EmptyFollow();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Aucun rappel trouvé pour ce suivi',
              style: tt.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Tirez vers le bas pour actualiser.',
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
