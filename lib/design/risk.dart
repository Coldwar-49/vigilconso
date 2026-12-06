import 'package:flutter/material.dart';
import 'package:vigiconso/design/tokens/app_colors.dart';

/// Niveau de risque d'un rappel : libellé et icône définis à un seul endroit (D-03, D-04).
enum RiskLevel {
  grave(label: 'Risque grave', icon: Icons.dangerous_outlined),
  modere(label: 'Risque modéré', icon: Icons.report_problem_outlined),
  faible(label: 'Risque faible', icon: Icons.check_circle_outline),
  inconnu(label: 'Risque non précisé', icon: Icons.help_outline);

  const RiskLevel({required this.label, required this.icon});

  final String label;
  final IconData icon;

  /// Classe un texte de risque libre. null et texte non reconnu donnent tous
  /// deux [inconnu] (l'ancien code distinguait surfaceContainerHighest/primary,
  /// mais la puce n'est jamais affichée quand le texte est null).
  static RiskLevel fromText(String? text) {
    if (text == null || text.isEmpty) return RiskLevel.inconnu;
    final r = text.toLowerCase();
    if (r.contains('grave') ||
        r.contains('sérieux') ||
        r.contains('serieux') ||
        r.contains('élevé') ||
        r.contains('eleve')) {
      return RiskLevel.grave;
    }
    if (r.contains('modéré') ||
        r.contains('moderé') ||
        r.contains('moyen')) {
      return RiskLevel.modere;
    }
    if (r.contains('faible') || r.contains('bénin') || r.contains('benin')) {
      return RiskLevel.faible;
    }
    return RiskLevel.inconnu;
  }
}

/// Couleurs de risque exposées via le thème (ThemeExtension).
@immutable
class RiskColors extends ThemeExtension<RiskColors> {
  const RiskColors({
    required this.grave,
    required this.modere,
    required this.faible,
    required this.inconnu,
    required this.onRisk,
  });

  final Color grave;
  final Color modere;
  final Color faible;
  final Color inconnu;
  final Color onRisk;

  static const RiskColors light = RiskColors(
    grave: AppColors.riskGraveLight,
    modere: AppColors.riskModereLight,
    faible: AppColors.riskFaibleLight,
    inconnu: AppColors.lightOnSurfaceVariant,
    onRisk: AppColors.onRiskLight,
  );

  static const RiskColors dark = RiskColors(
    grave: AppColors.riskGraveDark,
    modere: AppColors.riskModereDark,
    faible: AppColors.riskFaibleDark,
    inconnu: AppColors.darkOnSurfaceVariant,
    onRisk: AppColors.onRiskDark,
  );

  static const double badgeBackgroundAlpha = 0.12;

  Color colorFor(RiskLevel level) => switch (level) {
        RiskLevel.grave => grave,
        RiskLevel.modere => modere,
        RiskLevel.faible => faible,
        RiskLevel.inconnu => inconnu,
      };

  /// Fond de puce : couleur du risque à 12 % sur la surface.
  Color backgroundFor(RiskLevel level, Color surface) => Color.alphaBlend(
        colorFor(level).withValues(alpha: badgeBackgroundAlpha),
        surface,
      );

  @override
  RiskColors copyWith({
    Color? grave,
    Color? modere,
    Color? faible,
    Color? inconnu,
    Color? onRisk,
  }) =>
      RiskColors(
        grave: grave ?? this.grave,
        modere: modere ?? this.modere,
        faible: faible ?? this.faible,
        inconnu: inconnu ?? this.inconnu,
        onRisk: onRisk ?? this.onRisk,
      );

  @override
  RiskColors lerp(ThemeExtension<RiskColors>? other, double t) {
    if (other is! RiskColors) return this;
    return RiskColors(
      grave: Color.lerp(grave, other.grave, t)!,
      modere: Color.lerp(modere, other.modere, t)!,
      faible: Color.lerp(faible, other.faible, t)!,
      inconnu: Color.lerp(inconnu, other.inconnu, t)!,
      onRisk: Color.lerp(onRisk, other.onRisk, t)!,
    );
  }
}

extension RiskColorsContext on BuildContext {
  /// Couleurs de risque du thème ; repli si l'extension est absente (tests,
  /// MaterialApp sans AppTheme) pour ne jamais crasher (T-07-01).
  RiskColors get riskColors {
    final theme = Theme.of(this);
    return theme.extension<RiskColors>() ??
        (theme.brightness == Brightness.dark
            ? RiskColors.dark
            : RiskColors.light);
  }
}
