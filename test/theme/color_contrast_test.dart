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
  // Every primary and secondary text pair must meet WCAG AA (≥ 4.5 : 1).
  const textPairs = <String, (Color, Color)>{
    'label on light canvas': (AppColors.label, AppColors.background),
    'label on white card': (AppColors.label, AppColors.surface),
    'label on dark surface': (AppColors.labelDark, AppColors.surfaceDarkBase),
    'secondaryLabel on light canvas': (
      AppColors.secondaryLabel,
      AppColors.background,
    ),
    'secondaryLabel on white card': (
      AppColors.secondaryLabel,
      AppColors.surface,
    ),
    'secondaryLabel on dark surface': (
      AppColors.secondaryLabelDark,
      AppColors.surfaceDarkBase,
    ),
    'onAccent on light slate accent': (AppColors.onAccent, AppColors.accent),
    'onAccentDark on dark accent': (
      AppColors.onAccentDark,
      AppColors.accentDark,
    ),
    'onAccentSoft on light accentSoft': (
      AppColors.onAccentSoft,
      AppColors.accentSoft,
    ),
    'onAccentSoftDark on dark accentSoft': (
      AppColors.onAccentSoftDark,
      AppColors.accentSoftDark,
    ),
    'onBrandGold on brandGold': (AppColors.onBrandGold, AppColors.brandGold),
    'onBrandGoldSoft on brandGoldSoft': (
      AppColors.onBrandGoldSoft,
      AppColors.brandGoldSoft,
    ),
    'onBrandGoldSoftDark on brandGoldSoftDark': (
      AppColors.onBrandGoldSoftDark,
      AppColors.brandGoldSoftDark,
    ),
    'neutral icon glyph on icon surface (light)': (
      AppColors.iconGlyph,
      AppColors.iconSurface,
    ),
    'neutral icon glyph on icon surface (dark)': (
      AppColors.iconGlyphDark,
      AppColors.iconSurfaceDark,
    ),
    'tint on light canvas': (AppColors.tint, AppColors.background),
    'tint on dark surface': (AppColors.tintDark, AppColors.surfaceDarkBase),
    'success on light canvas': (AppColors.successLight, AppColors.background),
    'danger on light canvas': (AppColors.dangerLight, AppColors.background),
    'warning on light canvas': (AppColors.warningLight, AppColors.background),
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
