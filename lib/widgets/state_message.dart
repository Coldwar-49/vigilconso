// D-05 — état vide / erreur partagé par les écrans.
import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';

/// Icône dans un cercle, titre, texte et action facultative.
///
/// Défilable par défaut : donné directement à `PullToRefresh`, toute la surface
/// répond au geste. Mettre [scrollable] à false dans une liste déjà défilante.
class StateMessage extends StatelessWidget {
  const StateMessage({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.actionLoading = false,
    this.actionVariant = AppButtonVariant.secondary,
    this.isError = false,
    this.scrollable = true,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final bool actionLoading;
  final AppButtonVariant actionVariant;
  final bool isError;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final text = message;
    final label = actionLabel;
    final column = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: isError ? cs.errorContainer : cs.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(icon,
                size: 48,
                color: isError ? cs.onErrorContainer : cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(title, style: tt.titleMedium, textAlign: TextAlign.center),
        if (text != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            text,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            textAlign: TextAlign.center,
          ),
        ],
        if (label != null && onAction != null) ...[
          const SizedBox(height: AppSpacing.xl),
          AppButton(
            label: label,
            icon: actionIcon,
            variant: actionVariant,
            loading: actionLoading,
            onPressed: onAction,
          ),
        ],
      ],
    );
    final padded = Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      // Une erreur qui apparaît est annoncée.
      child: isError
          ? Semantics(container: true, liveRegion: true, child: column)
          : column,
    );
    if (!scrollable) return Center(child: padded);
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: box.hasBoundedWidth ? box.maxWidth : 0,
            minHeight: box.hasBoundedHeight ? box.maxHeight : 0,
          ),
          child: Center(child: padded),
        ),
      ),
    );
  }
}
