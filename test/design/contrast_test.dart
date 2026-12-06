import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vigiconso/design/app_theme.dart';
import 'package:vigiconso/design/risk.dart';
import 'package:vigiconso/design/tokens/app_colors.dart';

double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

void main() {
  const seuil = 4.5;
  for (final entry in {'clair': AppTheme.light, 'sombre': AppTheme.dark}.entries) {
    final nom = entry.key;
    final theme = entry.value;
    final cs = theme.colorScheme;
    final risk = theme.extension<RiskColors>()!;

    void check(String label, Color fg, Color bg) {
      final c = contrast(fg, bg);
      expect(c, greaterThanOrEqualTo(seuil),
          reason: '$nom $label = ${c.toStringAsFixed(2)}');
    }

    test('contrastes $nom : couples du thème', () {
      check('primary/onPrimary', cs.primary, cs.onPrimary);
      check('secondary/onSecondary', cs.secondary, cs.onSecondary);
      check('onSurface/surface', cs.onSurface, cs.surface);
      check('onSurfaceVariant/surface', cs.onSurfaceVariant, cs.surface);
      check('onSurface/scaffold', cs.onSurface, theme.scaffoldBackgroundColor);
      check('error/onError', cs.error, cs.onError);
      check('onPrimaryContainer/primaryContainer', cs.onPrimaryContainer,
          cs.primaryContainer);
      check('onSecondaryContainer/secondaryContainer',
          cs.onSecondaryContainer, cs.secondaryContainer);
      check('onErrorContainer/errorContainer', cs.onErrorContainer,
          cs.errorContainer);
    });

    test('contrastes $nom : conteneurs de surface', () {
      for (final (n, bg) in [
        ('surfaceContainerLow', cs.surfaceContainerLow),
        ('surfaceContainer', cs.surfaceContainer),
        ('surfaceContainerHigh', cs.surfaceContainerHigh),
        ('surfaceContainerHighest', cs.surfaceContainerHighest),
      ]) {
        check('onSurfaceVariant/$n', cs.onSurfaceVariant, bg);
      }
      check('onSurface/surfaceContainerHighest', cs.onSurface,
          cs.surfaceContainerHighest);
    });

    test('contrastes $nom : niveaux de risque', () {
      for (final level in RiskLevel.values) {
        final c = risk.colorFor(level);
        check('${level.name} vs surface', c, cs.surface);
        check('${level.name} vs fond puce', c,
            risk.backgroundFor(level, cs.surface));
        if (level != RiskLevel.inconnu) {
          check('onRisk vs ${level.name}', risk.onRisk, c);
        }
      }
    });

    test('contrastes $nom : accents', () {
      for (var i = 0; i < 6; i++) {
        check('accent $i', AppColors.accent(i, cs.brightness), cs.surface);
      }
    });
  }
}
