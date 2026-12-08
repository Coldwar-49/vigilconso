import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';

/// `SearchBar` de la liste et de la recherche, accessible : le champ occupe
/// 48 dp de haut et la zone tactile qui l'entoure porte un libellé.
class ProductSearchBar extends StatelessWidget {
  const ProductSearchBar({
    super.key,
    required this.controller,
    this.focusNode,
    required this.trailing,
    required this.onChanged,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final List<Widget> trailing;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final base = Theme.of(context).textTheme.bodyLarge!;
    // `SearchBar` réduit son champ à la hauteur de ligne, sans marge réglable :
    // c'est donc l'interligne qui l'amène à 48 dp.
    final size = MediaQuery.textScalerOf(context).scale(base.fontSize!);
    final style = base.copyWith(
      height: math.max(base.height ?? 1, AppSpacing.xxxl / size),
      leadingDistribution: TextLeadingDistribution.even,
    );
    return Semantics(
      container: true,
      label: 'Recherche',
      child: SearchBar(
        controller: controller,
        focusNode: focusNode,
        hintText: 'Produit ou marque...',
        textStyle: WidgetStatePropertyAll(style),
        hintStyle:
            WidgetStatePropertyAll(style.copyWith(color: cs.onSurfaceVariant)),
        leading: const Icon(Icons.search),
        trailing: trailing,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
      ),
    );
  }
}
