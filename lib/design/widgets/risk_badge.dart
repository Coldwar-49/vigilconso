import 'package:flutter/material.dart';
import 'package:vigiconso/design/tokens/app_spacing.dart';

/// Badge de danger partagé : style neutre unique, texte réel et entier (D-06).
/// Aucun niveau n'est déduit du texte (D-02).
class RiskBadge extends StatelessWidget {
  const RiskBadge({super.key, required this.text});

  /// Texte réel affiché tel quel.
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Danger : $text',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, size: 16, color: cs.onSurface),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: cs.onSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
