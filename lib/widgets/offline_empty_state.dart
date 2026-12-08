// D-05 / D-07 — mentions hors ligne partagées (liste, Fil, recherche).
// Sécurité : ne jamais affirmer qu'aucun rappel n'existe quand on est hors ligne.
import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';
import 'package:vigiconso/widgets/state_message.dart';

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
  const OfflineEmptyState(
      {super.key, this.limitedTo30Days = true, this.scrollable = true});

  final bool limitedTo30Days;

  /// Voir [StateMessage.scrollable].
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    // StateMessage défile sur toute la surface : le geste d'actualisation
    // répond partout, pas seulement sur le texte.
    return StateMessage(
      scrollable: scrollable,
      icon: Icons.cloud_off,
      title: 'Aucun résultat dans les données hors ligne',
      message: limitedTo30Days
          ? 'Seuls les rappels des 30 derniers jours sont disponibles hors ligne. '
              'Des rappels plus anciens peuvent exister : connectez-vous pour une vérification complète.'
          : 'Les données hors ligne sont incomplètes. '
              'Des rappels peuvent exister : connectez-vous pour une vérification complète.',
    );
  }
}
