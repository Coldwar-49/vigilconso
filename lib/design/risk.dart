import 'package:flutter/material.dart';
import 'package:vigiconso/design/tokens/app_colors.dart';

/// Couleurs du résultat de scan (rappelé / non rappelé), exposées via le thème
/// (ThemeExtension). Elles ne traduisent aucun niveau de risque d'un rappel.
@immutable
class RiskColors extends ThemeExtension<RiskColors> {
  const RiskColors({
    required this.grave,
    required this.faible,
  });

  /// Produit rappelé.
  final Color grave;

  /// Aucun rappel trouvé.
  final Color faible;

  static const RiskColors light = RiskColors(
    grave: AppColors.riskGraveLight,
    faible: AppColors.riskFaibleLight,
  );

  static const RiskColors dark = RiskColors(
    grave: AppColors.riskGraveDark,
    faible: AppColors.riskFaibleDark,
  );

  @override
  RiskColors copyWith({Color? grave, Color? faible}) => RiskColors(
        grave: grave ?? this.grave,
        faible: faible ?? this.faible,
      );

  @override
  RiskColors lerp(ThemeExtension<RiskColors>? other, double t) {
    if (other is! RiskColors) return this;
    return RiskColors(
      grave: Color.lerp(grave, other.grave, t)!,
      faible: Color.lerp(faible, other.faible, t)!,
    );
  }
}

extension RiskColorsContext on BuildContext {
  /// Couleurs du résultat de scan du thème ; repli si l'extension est absente (tests,
  /// MaterialApp sans AppTheme) pour ne jamais crasher (T-07-01).
  RiskColors get riskColors {
    final theme = Theme.of(this);
    return theme.extension<RiskColors>() ??
        (theme.brightness == Brightness.dark
            ? RiskColors.dark
            : RiskColors.light);
  }
}
