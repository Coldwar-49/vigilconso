import 'package:flutter/material.dart';
import 'package:vigiconso/design/tokens/app_spacing.dart';

/// Pastille de statut (NON LU, NOUVEAU). L'espacement entre badges est géré par l'appelant.
class AppBadge extends StatelessWidget {
  const AppBadge({
    super.key,
    required this.label,
    this.semanticsLabel,
    this.background,
    this.foreground,
  });

  final String label;

  /// Texte lu à la place de [label] (les capitales sont mal lues).
  final String? semanticsLabel;
  final Color? background;
  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: background ?? cs.primary,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        semanticsLabel: semanticsLabel,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: foreground ?? cs.onPrimary,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
      ),
    );
  }
}
