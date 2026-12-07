import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/theme/app_colors.dart';

/// WCAG 2 contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  // Text pairs from docs/ui-redesign-plan.md section 3.4. Body text needs
  // 4.5 : 1 (WCAG AA).
  const textPairs = <String, (Color, Color)>{
    'label on white': (AppColors.label, AppColors.background),
    'label on dark surface': (AppColors.labelDark, AppColors.surfaceDarkBase),
    'secondaryLabel on white': (AppColors.secondaryLabel, AppColors.background),
    'secondaryLabel on dark surface': (
      AppColors.secondaryLabelDark,
      AppColors.surfaceDarkBase,
    ),
    'ink on gold accent': (AppColors.onAccent, AppColors.accent),
    'black on dark accent': (AppColors.onAccentDark, AppColors.accentDark),
    'ink on cream': (AppColors.onAccentSoft, AppColors.accentSoft),
    'dark onAccentSoft on dark accentSoft': (
      AppColors.onAccentSoftDark,
      AppColors.accentSoftDark,
    ),
    'terracotta tint on white': (AppColors.tint, AppColors.background),
    'terracotta tint on cream tile': (AppColors.tint, AppColors.accentSoft),
    'dark tint on dark surface': (
      AppColors.tintDark,
      AppColors.surfaceDarkBase,
    ),
    'dark tint on dark tile': (
      AppColors.tintDark,
      AppColors.surfaceElevatedDark,
    ),
    'success on white': (AppColors.successLight, AppColors.background),
    'danger on white': (AppColors.dangerLight, AppColors.background),
    'warning on white': (AppColors.warningLight, AppColors.background),
    'success on dark': (AppColors.successDark, AppColors.surfaceDarkBase),
    'danger on dark': (AppColors.dangerDark, AppColors.surfaceDarkBase),
    'warning on dark': (AppColors.warningDark, AppColors.surfaceDarkBase),
  };

  for (final entry in textPairs.entries) {
    test('${entry.key} meets 4.5 : 1', () {
      final (fg, bg) = entry.value;
      expect(contrast(fg, bg), greaterThanOrEqualTo(4.5));
    });
  }

  test('legacy shared status colours stay readable in both modes', () {
    for (final c in [AppColors.success, AppColors.error]) {
      expect(contrast(c, AppColors.background), greaterThanOrEqualTo(4.0));
      expect(contrast(c, AppColors.surfaceDarkBase), greaterThanOrEqualTo(3.0));
    }
  });
}
