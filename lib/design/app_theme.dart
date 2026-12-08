import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:vigiconso/design/app_typography.dart';
import 'package:vigiconso/design/motion.dart';
import 'package:vigiconso/design/risk.dart';
import 'package:vigiconso/design/tokens/app_colors.dart';
import 'package:vigiconso/design/tokens/app_spacing.dart';

/// Transition de [delegate], sans aucun mouvement si l'utilisateur le demande.
/// Le geste de retour de [delegate] reste en place.
class ReducibleTransitionsBuilder extends PageTransitionsBuilder {
  const ReducibleTransitionsBuilder(this.delegate);

  final PageTransitionsBuilder delegate;

  @override
  Duration get transitionDuration => delegate.transitionDuration;

  @override
  Duration get reverseTransitionDuration => delegate.reverseTransitionDuration;

  // Sinon la page précédente suivrait encore la transition Cupertino.
  @override
  DelegatedTransitionBuilder? get delegatedTransition {
    final inner = delegate.delegatedTransition;
    if (inner == null) return null;
    return (context, animation, secondaryAnimation, allowSnapshotting, child) =>
        reduceMotionOf(context)
            ? child
            : inner(context, animation, secondaryAnimation, allowSnapshotting,
                child);
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!reduceMotionOf(context)) {
      return delegate.buildTransitions<T>(
          route, context, animation, secondaryAnimation, child);
    }
    // Retour : la page quittée disparaît aussitôt, au lieu de rester figée le
    // temps de la transition. Pendant le geste, elle reste affichée.
    final leaving = animation.status == AnimationStatus.reverse &&
        !route.popGestureInProgress;
    return delegate.buildTransitions<T>(
      route,
      context,
      leaving ? kAlwaysDismissedAnimation : kAlwaysCompleteAnimation,
      kAlwaysDismissedAnimation,
      child,
    );
  }
}

/// Thèmes clair et sombre de VigilConso, construits par une seule fonction.
abstract final class AppTheme {
  static final ThemeData light = _build(
    _lightScheme,
    RiskColors.light,
    AppColors.lightBackground,
    AppColors.lightShadow,
  );
  static final ThemeData dark = _build(
    _darkScheme,
    RiskColors.dark,
    AppColors.darkBackground,
    AppColors.darkShadow,
  );

  // fromSeed seul donne des teintes pastel : copyWith impose la palette.
  static final ColorScheme _lightScheme = ColorScheme.fromSeed(
    seedColor: AppColors.brandBlue,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.brandBlue,
    onPrimary: AppColors.lightSurface,
    primaryContainer: AppColors.lightPrimaryContainer,
    onPrimaryContainer: AppColors.lightOnPrimaryContainer,
    secondary: AppColors.brandGreen,
    onSecondary: AppColors.lightSurface,
    secondaryContainer: AppColors.lightSecondaryContainer,
    onSecondaryContainer: AppColors.lightOnSecondaryContainer,
    tertiary: AppColors.brandGreen,
    onTertiary: AppColors.lightSurface,
    error: AppColors.lightError,
    onError: AppColors.lightSurface,
    errorContainer: AppColors.lightErrorContainer,
    onErrorContainer: AppColors.lightOnErrorContainer,
    surface: AppColors.lightSurface,
    onSurface: AppColors.lightOnSurface,
    onSurfaceVariant: AppColors.lightOnSurfaceVariant,
    outline: AppColors.lightOutline,
    outlineVariant: AppColors.lightOutlineVariant,
    surfaceContainerLowest: AppColors.lightSurface,
    surfaceContainerLow: AppColors.lightSurfaceContainerLow,
    surfaceContainer: AppColors.lightSurfaceContainer,
    surfaceContainerHigh: AppColors.lightSurfaceContainerHigh,
    surfaceContainerHighest: AppColors.lightSurfaceContainerHighest,
    surfaceTint: Colors.transparent,
  );

  static final ColorScheme _darkScheme = ColorScheme.fromSeed(
    seedColor: AppColors.brandBlue,
    brightness: Brightness.dark,
  ).copyWith(
    primary: AppColors.darkPrimary,
    onPrimary: AppColors.darkOnPrimary,
    primaryContainer: AppColors.darkPrimaryContainer,
    onPrimaryContainer: AppColors.darkOnPrimaryContainer,
    secondary: AppColors.darkSecondary,
    onSecondary: AppColors.darkOnSecondary,
    secondaryContainer: AppColors.darkSecondaryContainer,
    onSecondaryContainer: AppColors.darkOnSecondaryContainer,
    tertiary: AppColors.darkSecondary,
    onTertiary: AppColors.darkOnSecondary,
    error: AppColors.darkError,
    onError: AppColors.darkOnError,
    errorContainer: AppColors.darkErrorContainer,
    onErrorContainer: AppColors.darkOnErrorContainer,
    surface: AppColors.darkSurface,
    onSurface: AppColors.darkOnSurface,
    onSurfaceVariant: AppColors.darkOnSurfaceVariant,
    outline: AppColors.darkOutline,
    outlineVariant: AppColors.darkOutlineVariant,
    surfaceContainerLowest: AppColors.darkBackground,
    surfaceContainerLow: AppColors.darkSurfaceContainerLow,
    surfaceContainer: AppColors.darkSurfaceContainer,
    surfaceContainerHigh: AppColors.darkSurfaceContainerHigh,
    surfaceContainerHighest: AppColors.darkSurfaceContainerHighest,
    surfaceTint: Colors.transparent,
  );

  static ThemeData _build(
    ColorScheme cs,
    RiskColors risk,
    Color background,
    Color shadow,
  ) {
    final text = AppTypography.textTheme(cs.onSurface);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppRadius.md),
    );
    const buttonPadding = EdgeInsets.symmetric(
      horizontal: AppSpacing.xl,
      vertical: AppSpacing.md,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: cs.brightness,
      colorScheme: cs,
      scaffoldBackgroundColor: background,
      fontFamily: AppTypography.fontFamily,
      textTheme: text,
      extensions: <ThemeExtension<dynamic>>[risk],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android:
              ReducibleTransitionsBuilder(CupertinoPageTransitionsBuilder()),
          TargetPlatform.iOS:
              ReducibleTransitionsBuilder(CupertinoPageTransitionsBuilder()),
          TargetPlatform.windows:
              ReducibleTransitionsBuilder(FadeUpwardsPageTransitionsBuilder()),
          TargetPlatform.linux:
              ReducibleTransitionsBuilder(FadeUpwardsPageTransitionsBuilder()),
          TargetPlatform.macOS:
              ReducibleTransitionsBuilder(CupertinoPageTransitionsBuilder()),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: cs.onSurface,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: text.titleLarge,
      ),
      cardTheme: CardThemeData(
        color: cs.surface,
        elevation: 1,
        shadowColor: shadow,
        surfaceTintColor: Colors.transparent,
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: text.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 48),
          padding: buttonPadding,
          side: BorderSide(color: cs.outline),
          shape: buttonShape,
          textStyle: text.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: text.labelLarge,
          shape: buttonShape,
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: text.labelMedium,
        side: BorderSide(color: cs.outlineVariant),
        selectedColor: cs.primaryContainer,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        // Texte agrandi : un message de validation reste lisible en entier.
        errorMaxLines: 3,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 3,
        shadowColor: shadow,
        backgroundColor: cs.surface,
        indicatorColor: cs.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: cs.outlineVariant,
        space: AppSpacing.lg,
      ),
    );
  }
}
