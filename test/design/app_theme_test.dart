import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/app_theme.dart';
import 'package:vigiconso/design/risk.dart';
import 'package:vigiconso/design/tokens/app_spacing.dart';

List<TextStyle?> _styles(TextTheme t) => [
      t.displayLarge, t.displayMedium, t.displaySmall,
      t.headlineLarge, t.headlineMedium, t.headlineSmall,
      t.titleLarge, t.titleMedium, t.titleSmall,
      t.bodyLarge, t.bodyMedium, t.bodySmall,
      t.labelLarge, t.labelMedium, t.labelSmall,
    ];

void main() {
  test('thème clair', () {
    final t = AppTheme.light;
    expect(t.useMaterial3, true);
    expect(t.brightness, Brightness.light);
    expect(t.colorScheme.primary, const Color(0xFF0B3D91));
    expect(t.colorScheme.primary, isNot(const Color(0xFFCC1421)));
    expect(t.colorScheme.secondary, const Color(0xFF17784B));
    expect(t.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(t.scaffoldBackgroundColor, const Color(0xFFF6F8FC));
    expect(t.extension<RiskColors>(), RiskColors.light);
  });

  test('thème sombre', () {
    final t = AppTheme.dark;
    expect(t.brightness, Brightness.dark);
    expect(t.scaffoldBackgroundColor, const Color(0xFF0B1426));
    expect(t.colorScheme.surface, const Color(0xFF121E36));
    expect(t.colorScheme.primary, const Color(0xFF8FB4FF));
    expect(t.extension<RiskColors>(), RiskColors.dark);
  });

  test('cartes', () {
    for (final t in [AppTheme.light, AppTheme.dark]) {
      expect(t.cardTheme.elevation, 1);
      final shape = t.cardTheme.shape! as RoundedRectangleBorder;
      expect(shape.borderRadius, BorderRadius.circular(20));
    }
  });

  test('transitions de page', () {
    final b = AppTheme.light.pageTransitionsTheme.builders;
    PageTransitionsBuilder wrapped(TargetPlatform p) =>
        (b[p]! as ReducibleTransitionsBuilder).delegate;
    expect(wrapped(TargetPlatform.windows),
        isA<FadeUpwardsPageTransitionsBuilder>());
    expect(wrapped(TargetPlatform.android),
        isA<CupertinoPageTransitionsBuilder>());
  });

  test('typographie Inter, 11 px minimum', () {
    for (final t in [AppTheme.light, AppTheme.dark]) {
      final styles = _styles(t.textTheme);
      expect(styles.length, 15);
      for (final s in styles) {
        expect(s!.fontFamily, 'Inter');
        expect(s.fontSize, greaterThanOrEqualTo(11));
      }
      expect(t.textTheme.titleLarge!.fontSize, 22);
      expect(t.textTheme.titleMedium!.fontSize, 16);
      expect(t.textTheme.bodyLarge!.fontSize, 16);
      expect(t.textTheme.bodyMedium!.fontSize, 14);
      expect(t.textTheme.bodySmall!.fontSize, 12);
      expect(t.textTheme.labelSmall!.fontSize, 11);
    }
  });

  test('tokens', () {
    expect([
      AppSpacing.xxs, AppSpacing.xs, AppSpacing.sm, AppSpacing.md,
      AppSpacing.lg, AppSpacing.xl, AppSpacing.xxl, AppSpacing.xxxl,
    ], [2, 4, 8, 12, 16, 24, 32, 48]);
    expect([
      AppRadius.xs, AppRadius.sm, AppRadius.md, AppRadius.lg, AppRadius.pill,
    ], [4, 8, 12, 20, 999]);
  });
}
