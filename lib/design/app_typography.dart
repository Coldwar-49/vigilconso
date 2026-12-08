import 'package:flutter/material.dart';

/// Échelle typographique unique (D-05, D-06) : Inter, 11 px minimum.
abstract final class AppTypography {
  static const String fontFamily = 'Inter';

  static TextTheme textTheme(Color color) => TextTheme(
        displayLarge: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 57,
          fontWeight: FontWeight.w400,
          height: 1.12,
        ),
        displayMedium: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 45,
          fontWeight: FontWeight.w400,
          height: 1.16,
        ),
        displaySmall: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 36,
          fontWeight: FontWeight.w400,
          height: 1.22,
        ),
        headlineLarge: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 32,
          fontWeight: FontWeight.w700,
          height: 1.25,
        ),
        headlineMedium: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 28,
          fontWeight: FontWeight.w700,
          height: 1.29,
        ),
        headlineSmall: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.33,
        ),
        titleLarge: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          height: 1.27,
        ),
        titleMedium: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          height: 1.5,
        ),
        titleSmall: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.43,
        ),
        bodyLarge: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.43,
        ),
        bodySmall: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w400,
          height: 1.33,
        ),
        labelLarge: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          height: 1.43,
        ),
        labelMedium: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          height: 1.33,
        ),
        labelSmall: TextStyle(
          fontFamily: fontFamily,
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          height: 1.45,
          letterSpacing: 0.3,
        ),
      );
}

/// Texte très agrandi : les mises en page serrées passent à leur variante aérée
/// pour ne rien masquer.
bool largeTextOf(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) >= 1.5;
