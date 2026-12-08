import 'package:flutter/material.dart';
import 'package:vigiconso/design/tokens/app_spacing.dart';

/// Carte douce partagée : forme et ombre héritées du cardTheme (rayon 20, élévation 1).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.margin,
    this.color,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, child: content);
    }
    if (onTap != null || semanticLabel != null) {
      content = Semantics(
        container: true,
        button: onTap != null,
        label: semanticLabel,
        child: content,
      );
    }
    return Card(
      margin: margin,
      color: color,
      clipBehavior: Clip.hardEdge,
      child: content,
    );
  }
}
