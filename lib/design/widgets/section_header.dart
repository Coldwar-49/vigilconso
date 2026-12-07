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

  /// En dessous de cette largeur, l'action passe sous le titre.
  static const double kTrailingWrapWidth = 320;

  /// Au-delà de cet agrandissement du texte, l'action passe sous le titre.
  static const double kTrailingWrapScale = 1.3;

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
      style: compact ? tt.titleMedium : tt.titleLarge,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    final titleRow = [
      bar,
      const SizedBox(width: AppSpacing.sm),
      Expanded(child: label),
    ];
    final action = trailing;
    return Semantics(
      header: true,
      child: action == null
          ? Row(children: titleRow)
          : LayoutBuilder(
              builder: (context, constraints) {
                final narrow = constraints.hasBoundedWidth &&
                    constraints.maxWidth < kTrailingWrapWidth;
                final large = MediaQuery.textScalerOf(context).scale(1) >
                    kTrailingWrapScale;
                if (!narrow && !large) {
                  return Row(children: [...titleRow, action]);
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(children: titleRow),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(
                          start: AppSpacing.md),
                      child: action,
                    ),
                  ],
                );
              },
            ),
    );
  }
}
