// D-05 / D-07 — mentions hors ligne partagées (liste, Fil, recherche).
// Sécurité : ne jamais affirmer qu'aucun rappel n'existe quand on est hors ligne.
import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';

const String kOfflineLimitText =
    'Hors ligne : résultats limités aux 30 derniers jours';

/// Ligne discrète rappelant la limite des 30 jours.
class OfflineLimitNotice extends StatelessWidget {
  const OfflineLimitNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      child: Row(
        children: [
          Icon(Icons.cloud_off, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Text(
              kOfflineLimitText,
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: cs.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }
}

/// État vide neutre hors ligne (jamais « Aucun rappel »).
class OfflineEmptyState extends StatelessWidget {
  const OfflineEmptyState({super.key, this.limitedTo30Days = true});

  final bool limitedTo30Days;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final body = limitedTo30Days
        ? 'Seuls les rappels des 30 derniers jours sont disponibles hors ligne. '
            'Des rappels plus anciens peuvent exister : connectez-vous pour une vérification complète.'
        : 'Les données hors ligne sont incomplètes. '
            'Des rappels peuvent exister : connectez-vous pour une vérification complète.';
    return Center(
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.cloud_off, size: 48, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Aucun résultat dans les données hors ligne',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              body,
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
}
