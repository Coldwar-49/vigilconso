import 'package:flutter/material.dart';
import 'package:vigiconso/design/tokens/app_spacing.dart';

/// En-tête de section : barre d'accent + titre (+ action optionnelle).
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.accentColor,
    this.trailing,
    this.compact = false,
  });

  final String title;
  final Color? accentColor;
  final Widget? trailing;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final bar = Container(
      width: 4,
      height: compact ? 18 : 22,
      decoration: BoxDecoration(
        color: accentColor ?? cs.primary,
        borderRadius: BorderRadius.circular(AppRadius.xs),
      ),
    );
    final label = Text(
      title,
      // Sans limite de lignes : un titre agrandi n'est jamais coupé.
      style: compact ? tt.titleMedium : tt.titleLarge,
    );
    const gap = SizedBox(width: AppSpacing.sm);
    final action = trailing;
    return Semantics(
      header: true,
      child: action == null
          ? Row(children: [bar, gap, Expanded(child: label)])
          // Pleine largeur : sans elle, spaceBetween n'aligne plus à droite.
          : SizedBox(
              width: double.infinity,
              // L'action ne passe sous le titre que si la place manque.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                runSpacing: AppSpacing.xs,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [bar, gap, Flexible(child: label)],
                  ),
                  action,
                ],
              ),
            ),
    );
  }
}
