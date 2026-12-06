import 'package:flutter/material.dart';
import 'package:vigiconso/design/risk.dart';
import 'package:vigiconso/design/tokens/app_spacing.dart';

/// Badge de risque partagé : icône + texte réel du rappel + couleur du niveau.
/// Jamais la couleur seule (D-04) : l'icône et le libellé Semantics portent le niveau.
class RiskBadge extends StatelessWidget {
  const RiskBadge({super.key, required this.text, this.level});

  /// Texte réel affiché tel quel.
  final String text;

  /// null : niveau déduit de [text] par [RiskLevel.fromText].
  final RiskLevel? level;

  @override
  Widget build(BuildContext context) {
    final lvl = level ?? RiskLevel.fromText(text);
    final rc = context.riskColors;
    final cs = Theme.of(context).colorScheme;
    final color = rc.colorFor(lvl);
    return Semantics(
      label: '${lvl.label} : $text',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        decoration: BoxDecoration(
          color: rc.backgroundFor(lvl, cs.surface),
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(lvl.icon, size: 14, color: color),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                text,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(color: color),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
