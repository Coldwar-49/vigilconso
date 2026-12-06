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
    return Semantics(
      header: true,
      child: Row(
        children: [
          Container(
            width: 4,
            height: compact ? 18 : 22,
            decoration: BoxDecoration(
              color: accentColor ?? cs.primary,
              borderRadius: BorderRadius.circular(AppRadius.xs),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              style: compact ? tt.titleMedium : tt.titleLarge,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
