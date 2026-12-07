import 'package:flutter/material.dart';

/// Largeur maximale du contenu sur les écrans larges.
const double kContentMaxWidth = 640;

/// Centre [child] en haut et borne sa largeur à [maxWidth].
class ContentWidth extends StatelessWidget {
  const ContentWidth(
      {super.key, required this.child, this.maxWidth = kContentMaxWidth});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
