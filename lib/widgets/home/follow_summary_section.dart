// Résumé « Mes alertes suivies » de l'accueil (HOME-04, D-08 à D-11).
// Sécurité : un compte inconnu n'est jamais affiché comme 0.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/providers/follow_summary_provider.dart';
import 'package:vigiconso/providers/navigation_provider.dart';
import 'package:vigiconso/providers/sync_provider.dart';
import 'package:vigiconso/screens/follow_rappels_screen.dart';
import 'package:vigiconso/widgets/home/category_icons.dart';
import 'package:vigiconso/widgets/offline_empty_state.dart';
import 'package:vigiconso/widgets/shimmer_loading.dart';
import 'package:vigiconso/widgets/state_fade.dart';

/// Hauteur minimale d'une ligne de suivi et taille de l'indicateur de chargement (UI-SPEC § 2).
const double kFollowRowMinHeight = 56;
const double kCounterSpinnerSize = 16;
const int kFollowSummaryMaxLines = 3;

const String _unavailableText =
    'Compteurs indisponibles. Tirez vers le bas pour réessayer.';
const String _staleText =
    'Compteurs non actualisés. Tirez vers le bas pour réessayer.';

String formatUnreadCount(int n) => n > 99 ? '99+' : '$n';

String unreadSemantics(String label, int n) => n == 0
    ? '$label, aucun rappel non lu'
    : n == 1
        ? '$label, 1 rappel non lu'
        : '$label, $n rappels non lus';

class FollowSummarySection extends ConsumerWidget {
  const FollowSummarySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(syncSuccessTickProvider,
        (_, __) => ref.invalidate(followRappelsProvider));
    final summary = ref.watch(followSummaryProvider);

    final String state;
    final Widget body;
    // hasValue d'abord : un rechargement garde le résumé affiché.
    if (summary.hasValue) {
      state = summary.requireValue.isEmpty ? 'empty' : 'data';
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: _content(context, ref, summary.requireValue),
      );
    } else if (summary.hasError) {
      state = 'error';
      // Jamais l'invitation : les suivis sont inconnus, pas absents.
      body = const AppCard(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Text(_unavailableText),
      );
    } else {
      state = 'loading';
      body = const _SummarySkeleton();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SectionHeader(title: 'Mes alertes suivies'),
        const SizedBox(height: AppSpacing.md),
        StateFade(stateKey: state, child: body),
      ],
    );
  }

  List<Widget> _content(
      BuildContext context, WidgetRef ref, FollowSummary summary) {
    final tt = Theme.of(context).textTheme;
    if (summary.isEmpty) {
      return [
        AppCard(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Suivez vos marques', style: tt.titleSmall),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Retrouvez ici les rappels des marques et catégories qui vous concernent.',
                style: tt.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              AppButton(
                label: 'Choisir mes marques',
                icon: Icons.add_alert_outlined,
                onPressed: () => ref
                    .read(navigationProvider.notifier)
                    .openAlertes(AlertesSubTab.abonnements),
              ),
            ],
          ),
        ),
      ];
    }
    final lines = summary.lines.take(kFollowSummaryMaxLines);
    return [
      AppCard(
        margin: EdgeInsets.zero,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (final line in lines) ...[
              _FollowRow(line),
              const Divider(height: 1),
            ],
            Center(
              child: AppButton(
                label: 'Voir tout',
                variant: AppButtonVariant.tertiary,
                onPressed: () => ref
                    .read(navigationProvider.notifier)
                    .openAlertes(AlertesSubTab.fil),
              ),
            ),
          ],
        ),
      ),
      if (summary.anyUnavailable) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(_unavailableText, style: tt.bodySmall),
      ],
      if (summary.anyStale) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(_staleText, style: tt.bodySmall),
      ],
      if (summary.anyFromLocal) ...[
        const SizedBox(height: AppSpacing.xs),
        Text(kOfflineLimitText, style: tt.bodySmall),
      ],
    ];
  }
}

class _FollowRow extends StatelessWidget {
  const _FollowRow(this.line);

  final FollowSummaryLine line;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final unread = line.unread;

    void open() => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                FollowRappelsScreen(follow: line.follow, title: line.label),
          ),
        );

    final String semantics;
    final Widget counter;
    if (unread != null) {
      semantics = unreadSemantics(line.label, unread) +
          (line.error ? ', non actualisé' : '');
      counter = AppBadge(
        label: formatUnreadCount(unread),
        background: unread > 0 ? cs.primary : cs.surfaceContainerHighest,
        foreground: unread > 0 ? cs.onPrimary : cs.onSurfaceVariant,
      );
    } else if (line.error) {
      semantics = '${line.label}, compteur indisponible';
      counter = Text('—', style: tt.bodyLarge);
    } else {
      semantics = '${line.label}, chargement du compteur';
      counter = const SizedBox(
        width: kCounterSpinnerSize,
        height: kCounterSpinnerSize,
        child: CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return Semantics(
      label: semantics,
      button: true,
      onTap: open,
      excludeSemantics: true,
      child: InkWell(
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: kFollowRowMinHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  line.follow.isBrand
                      ? Icons.storefront_outlined
                      : categoryIconFor(line.follow.value),
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    line.label,
                    style: tt.bodyLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                counter,
                Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Squelette pendant la lecture des abonnements.
class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    const bar =
        ShimmerBox(width: double.infinity, height: kCounterSpinnerSize);
    return const AppCard(
      margin: EdgeInsets.zero,
      padding: EdgeInsets.all(AppSpacing.lg),
      child: ShimmerLoading(
        child: Column(
          children: [
            bar,
            SizedBox(height: AppSpacing.lg),
            bar,
            SizedBox(height: AppSpacing.lg),
            bar,
          ],
        ),
      ),
    );
  }
}
