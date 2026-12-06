import 'package:flutter/material.dart';

/// Puce partagée : FilterChip si sélectionnable, sinon Chip (supprimable).
/// Le style vient du chipTheme d'AppTheme.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    this.icon,
    this.iconColor,
    this.selected = false,
    this.onSelected,
    this.onDeleted,
  });

  final String label;
  final IconData? icon;
  final Color? iconColor;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context) {
    final avatar = icon == null ? null : Icon(icon, size: 18, color: iconColor);
    if (onSelected != null) {
      return FilterChip(
        label: Text(label),
        avatar: avatar,
        selected: selected,
        onSelected: onSelected,
        showCheckmark: avatar == null,
      );
    }
    return Chip(label: Text(label), avatar: avatar, onDeleted: onDeleted);
  }
}
