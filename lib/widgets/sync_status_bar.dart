// OFFL-03 — indicateur de synchronisation (D-13 à D-16).
// Widget pur (valeurs simples) ; précédence : syncing > failed > offline > idle.
import 'package:flutter/material.dart';

import '../design/design.dart';
import '../models/sync_status.dart';
import '../utils/sync_date_format.dart';

class SyncStatusBar extends StatelessWidget {
  const SyncStatusBar({
    super.key,
    required this.status,
    this.onRetry,
    this.now,
  });

  final SyncStatus status;
  final VoidCallback? onRetry;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = Theme.of(context)
        .textTheme
        .labelSmall
        ?.copyWith(color: cs.onSurfaceVariant);
    final last = status.lastSuccessAt;

    if (status.phase == SyncPhase.syncing) {
      return _banner(
        cs,
        leading: SizedBox(
          width: 12,
          height: 12,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: cs.onSurfaceVariant,
          ),
        ),
        text: 'Synchronisation…',
        style: style,
      );
    }

    final failed = status.phase == SyncPhase.failed;

    if (status.offline) {
      return _banner(
        cs,
        leading: Icon(Icons.cloud_off, size: 14, color: cs.onSurfaceVariant),
        text: last == null
            ? 'Hors ligne'
            : 'Hors ligne · données du ${SyncDateFormat.absolute(last)}',
        style: style,
        retry: failed,
      );
    }

    if (failed) {
      return _banner(
        cs,
        leading: Icon(Icons.error_outline, size: 14, color: cs.error),
        text: last == null
            ? 'Échec de la synchronisation'
            : 'Échec de la synchronisation · données ${SyncDateFormat.format(last, now: now)}',
        style: style,
        retry: true,
      );
    }

    if (last == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      child: Text(
        'Mis à jour ${SyncDateFormat.format(last, now: now)}',
        style: style,
      ),
    );
  }

  Widget _banner(
    ColorScheme cs, {
    required Widget leading,
    required String text,
    TextStyle? style,
    bool retry = false,
  }) {
    return Container(
      width: double.infinity,
      color: cs.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      child: Row(
        children: [
          leading,
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            // Le bouton passe sous le texte quand la place manque.
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                Text(text, style: style),
                if (retry)
                  TextButton(
                    onPressed: onRetry,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, AppSpacing.xxxl),
                      padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm),
                    ),
                    child: const Text('Réessayer'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
