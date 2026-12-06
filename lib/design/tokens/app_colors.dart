import 'package:flutter/material.dart';

/// Palette brute de VigilConso (D-01, D-02, D-03, D-08).
/// Seuls les fichiers de lib/design/ référencent ces constantes directement ;
/// les écrans passent par Theme.of(context).colorScheme ou context.riskColors.
abstract final class AppColors {
  // Marque (D-01) : bleu profond + vert
  static const Color brandBlue = Color(0xFF0B3D91);
  static const Color brandGreen = Color(0xFF17784B);

  // Thème clair
  static const Color lightBackground = Color(0xFFF6F8FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightOnSurface = Color(0xFF0F1B2D);
  static const Color lightOnSurfaceVariant = Color(0xFF44506A);
  static const Color lightOutline = Color(0xFF7A869E);
  static const Color lightOutlineVariant = Color(0xFFD5DCE8);
  static const Color lightPrimaryContainer = Color(0xFFDCE6FA);
  static const Color lightOnPrimaryContainer = Color(0xFF0A2A63);
  static const Color lightSecondaryContainer = Color(0xFFD6F2E3);
  static const Color lightOnSecondaryContainer = Color(0xFF0B4A2C);
  static const Color lightError = Color(0xFFB3261E);
  static const Color lightErrorContainer = Color(0xFFF9DEDC);
  static const Color lightOnErrorContainer = Color(0xFF410E0B);
  static const Color lightSurfaceContainerLow = Color(0xFFF9FAFD);
  static const Color lightSurfaceContainer = Color(0xFFF1F4FA);
  static const Color lightSurfaceContainerHigh = Color(0xFFE9EEF7);
  static const Color lightSurfaceContainerHighest = Color(0xFFE1E7F2);
  static const Color lightShadow = Color(0x1F0B1426); // ombre douce 12 % bleu nuit (D-07)

  // Thème sombre bleu nuit (D-08)
  static const Color darkBackground = Color(0xFF0B1426);
  static const Color darkSurface = Color(0xFF121E36);
  static const Color darkSurfaceContainerLow = Color(0xFF101B31);
  static const Color darkSurfaceContainer = Color(0xFF16233D);
  static const Color darkSurfaceContainerHigh = Color(0xFF1A2944);
  static const Color darkSurfaceContainerHighest = Color(0xFF223355);
  static const Color darkOnSurface = Color(0xFFE6ECF7);
  static const Color darkOnSurfaceVariant = Color(0xFFB4C0D6);
  static const Color darkOutline = Color(0xFF6F7E9A);
  static const Color darkOutlineVariant = Color(0xFF2E3F5E);
  static const Color darkPrimary = Color(0xFF8FB4FF);
  static const Color darkOnPrimary = Color(0xFF002A6B);
  static const Color darkPrimaryContainer = Color(0xFF1C3F7A);
  static const Color darkOnPrimaryContainer = Color(0xFFDCE6FA);
  static const Color darkSecondary = Color(0xFF6FD3A0);
  static const Color darkOnSecondary = Color(0xFF00391F);
  static const Color darkSecondaryContainer = Color(0xFF125A39);
  static const Color darkOnSecondaryContainer = Color(0xFFD6F2E3);
  static const Color darkError = Color(0xFFFFB4AB);
  static const Color darkOnError = Color(0xFF690005);
  static const Color darkErrorContainer = Color(0xFF93000A);
  static const Color darkOnErrorContainer = Color(0xFFFFDAD6);
  static const Color darkShadow = Color(0x66000000);

  // Risque (D-03) : rouge = grave uniquement (D-02)
  static const Color riskGraveLight = Color(0xFFB71C1C);
  static const Color riskModereLight = Color(0xFFB23A00); // orange assombri : contraste >= 4.5 sur blanc
  static const Color riskFaibleLight = Color(0xFF1B5E20);
  static const Color riskGraveDark = Color(0xFFFF8A80);
  static const Color riskModereDark = Color(0xFFFFB74D);
  static const Color riskFaibleDark = Color(0xFF81C784);
  static const Color onRiskLight = Color(0xFFFFFFFF);
  static const Color onRiskDark = Color(0xFF0B1426);

  // Accents décoratifs (catégories, tuiles) : aucun rouge ni orange (réservés au risque, D-02)
  static const List<Color> accentsLight = [
    Color(0xFF0B3D91), // bleu marque
    Color(0xFF17784B), // vert
    Color(0xFF00707A), // sarcelle
    Color(0xFF4A4FB0), // indigo
    Color(0xFF7B4FA0), // violet
    Color(0xFF4D5B73), // ardoise
  ];
  static const List<Color> accentsDark = [
    Color(0xFF8FB4FF),
    Color(0xFF6FD3A0),
    Color(0xFF5CC8D0),
    Color(0xFFA9ADFF),
    Color(0xFFC9A6E8),
    Color(0xFFAEB9CC),
  ];

  /// Accent décoratif n° [index] (cyclique) adapté à la luminosité.
  static Color accent(int index, Brightness brightness) {
    final list = brightness == Brightness.dark ? accentsDark : accentsLight;
    return list[index % list.length];
  }
}
