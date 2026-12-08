// POLISH-04 : règle unique de réduction des animations.
import 'package:flutter/widgets.dart';

/// Durée des fondus de l'application.
const Duration kFadeDuration = Duration(milliseconds: 200);

/// Vrai si l'utilisateur demande moins de mouvement : « Supprimer les
/// animations » (Android) ou « Réduire les animations » (iOS, absent de
/// MediaQuery).
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    View.of(context).platformDispatcher.accessibilityFeatures.reduceMotion;

/// Pour les effets qui durent (boucle, contrôleur) : [reduceMotionOf] n'abonne
/// pas au réglage iOS, il faut observer son changement.
mixin ReduceMotionObserver<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  /// Réapplique le réglage ; l'écran est reconstruit ensuite.
  void applyMotionSetting();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    applyMotionSetting();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(applyMotionSetting);

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
