// POLISH-04 : fondu partagé entre chargement, contenu, vide et erreur.
import 'package:flutter/material.dart';
import 'package:vigiconso/design/design.dart';

/// Fondu de [kFadeDuration] quand [stateKey] change, instantané si les
/// animations sont réduites.
///
/// [stateKey] désigne le type d'état (chargement, contenu, vide...), jamais les
/// données : une actualisation ne relance pas le fondu. L'enfant sortant peut
/// encore construire ses éléments : ses `itemBuilder` doivent lire une copie
/// locale de la liste, pas un champ de l'écran.
class StateFade extends StatelessWidget {
  const StateFade({super.key, required this.stateKey, required this.child});

  final Object stateKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: reduceMotionOf(context) ? Duration.zero : kFadeDuration,
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeOut,
      // Sans clé : le constructeur par défaut reprend celle de l'état, en double
      // si un même état sort deux fois avant la fin du fondu.
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      // Les contraintes du parent passent telles quelles (listes, états
      // défilants sous « tirer pour actualiser »).
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.passthrough,
        alignment: Alignment.topCenter,
        children: [...previous, if (current != null) current],
      ),
      child: KeyedSubtree(key: ValueKey(stateKey), child: child),
    );
  }
}
