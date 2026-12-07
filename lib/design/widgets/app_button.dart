import 'package:flutter/material.dart';

enum AppButtonVariant { primary, secondary, tertiary, destructive }

/// Bouton partagé : le style vient des thèmes de boutons d'AppTheme.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = AppButtonVariant.primary,
    this.expand = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final AppButtonVariant variant;
  final bool expand;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final effective = loading ? null : onPressed;
    final Widget? leading = loading
        ? const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : (icon != null ? Icon(icon) : null);
    final text = Text(label);
    final cs = Theme.of(context).colorScheme;
    final destructiveStyle = FilledButton.styleFrom(
        backgroundColor: cs.error, foregroundColor: cs.onError);

    final Widget button = switch (variant) {
      AppButtonVariant.primary => leading != null
          ? FilledButton.icon(onPressed: effective, icon: leading, label: text)
          : FilledButton(onPressed: effective, child: text),
      AppButtonVariant.secondary => leading != null
          ? OutlinedButton.icon(
              onPressed: effective, icon: leading, label: text)
          : OutlinedButton(onPressed: effective, child: text),
      AppButtonVariant.tertiary => leading != null
          ? TextButton.icon(onPressed: effective, icon: leading, label: text)
          : TextButton(onPressed: effective, child: text),
      AppButtonVariant.destructive => leading != null
          ? FilledButton.icon(
              onPressed: effective,
              style: destructiveStyle,
              icon: leading,
              label: text)
          : FilledButton(
              onPressed: effective, style: destructiveStyle, child: text),
    };
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
