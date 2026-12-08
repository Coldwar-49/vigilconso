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
