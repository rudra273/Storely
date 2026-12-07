import 'package:flutter/material.dart';

/// Storely colours: the logo's yellow is the only fill accent, neutrals follow
/// Apple's system greys, and terracotta is used only for lines and glyphs.
/// See docs/ui-redesign-plan.md section 3.
///
/// New code should use the semantic `...Of(context)` helpers (they return the
/// light or dark value). The plain constants are the light-mode values.
class AppColors {
  // ---------------------------------------------------------------------------
  // Brand (logo colours)
  // ---------------------------------------------------------------------------

  /// Gold fill: primary buttons, Scan, selected states. Always ink on top.
  static const accent = Color(0xFFF2B630);
  static const accentDark = Color(0xFFFFD60A);
  static const onAccent = Color(0xFF1C1C1E);
  static const onAccentDark = Color(0xFF000000);

  /// Cream: selected chips, icon tiles, highlighted rows.
  static const accentSoft = Color(0xFFFFF0B8);
  static const accentSoftDark = Color(0xFF3A3115);
  static const onAccentSoft = Color(0xFF1C1C1E);
  static const onAccentSoftDark = Color(0xFFFFE68A);

  /// Hero card gradient (matches the app icon's Default and Dark tiles).
  static const heroStart = Color(0xFFF2B630);
  static const heroEnd = Color(0xFFD99A12);
  static const heroStartDark = Color(0xFF2C2C2E);
  static const heroEndDark = Color(0xFF1A1A1C);

  /// Lines and glyphs only (row icons, link text, accent lines). Never a fill.
  static const tint = Color(0xFF8C412B);
  static const tintDark = Color(0xFFFFD60A);

  // ---------------------------------------------------------------------------
  // Neutrals
  // ---------------------------------------------------------------------------

  static const background = Color(0xFFFFFFFF);
  static const backgroundDark = Color(0xFF000000);
  static const surfaceDarkBase = Color(0xFF1C1C1E);
  static const surfaceElevatedDark = Color(0xFF2C2C2E);
  static const fill = Color(0xFFE9E9EE);
  static const fillDark = Color(0xFF2C2C2E);
  static const softFill = Color(0xFFF2F2F7);

  static const label = Color(0xFF1C1C1E);
  static const labelDark = Color(0xFFFFFFFF);
  static const secondaryLabel = Color(0xFF6C6C70);
  static const secondaryLabelDark = Color(0xFFAEAEB2);

  /// Non-text only (chevrons, disabled glyphs, placeholders).
  static const tertiaryLabel = Color(0xFF8E8E93);

  static const separator = Color(0xFFC6C6C8);
  static const separatorDark = Color(0xFF38383A);
  static const cardBorder = Color(0xFFE5E5EA);
  static const cardBorderDark = Color(0xFF38383A);

  // ---------------------------------------------------------------------------
  // Status (text-safe). Always pair with a word or icon.
  // ---------------------------------------------------------------------------

  static const successLight = Color(0xFF1E7D34);
  static const successDark = Color(0xFF30D158);
  static const dangerLight = Color(0xFFC4161C);
  static const dangerDark = Color(0xFFFF6961);
  static const warningLight = Color(0xFFB25000);
  static const warningDark = Color(0xFFFFB340);

  // ---------------------------------------------------------------------------
  // Legacy names. They point at the new palette so existing screens change
  // colour at once; screens move to the semantic helpers phase by phase.
  // ---------------------------------------------------------------------------

  static const terracotta = tint;
  static const logoGold = accent;
  static const mutedGold = heroEnd;
  static const awningCream = accentSoft;
  static const warmCharcoal = label;
  static const warningInk = warningLight;

  static const navy = label;
  static const navyLight = surfaceElevatedDark;
  static const amber = accent;

  static const ink = label;
  static const inkMuted = secondaryLabel;
  static const inkFaint = secondaryLabel;

  static const textDark = ink;
  static const textMuted = inkMuted;
  static const cream = bg;
  static const creamDark = cardBorder;

  static const bg = background;
  static const surface = Color(0xFFFFFFFF);

  static const border = cardBorder;
  static const borderStrong = separator;

  // Shared by light and dark until screens use successOf / dangerOf, so these
  // are tuned to read on both white and #1C1C1E.
  static const success = Color(0xFF1F8F3A);
  static const error = Color(0xFFDC2626);
  static const warning = warningLight;

  static const darkBg = backgroundDark;
  static const darkSurface = surfaceDarkBase;
  static const darkSurfaceRaised = surfaceElevatedDark;
  static const darkInput = fillDark;
  static const darkInk = labelDark;
  static const darkInkMuted = secondaryLabelDark;
  static const darkInkFaint = secondaryLabelDark;
  static const darkBorder = cardBorderDark;
  static const darkBorderStrong = Color(0xFF48484A);

  // ---------------------------------------------------------------------------
  // Context helpers
  // ---------------------------------------------------------------------------

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color _pick(BuildContext context, Color light, Color dark) =>
      isDark(context) ? dark : light;

  // Semantic tokens (use these in new code).
  static Color accentOf(BuildContext context) =>
      _pick(context, accent, accentDark);
  static Color onAccentOf(BuildContext context) =>
      _pick(context, onAccent, onAccentDark);
  static Color accentSoftOf(BuildContext context) =>
      _pick(context, accentSoft, accentSoftDark);
  static Color onAccentSoftOf(BuildContext context) =>
      _pick(context, onAccentSoft, onAccentSoftDark);
  static Color tintOf(BuildContext context) => _pick(context, tint, tintDark);
  static List<Color> heroGradientOf(BuildContext context) => isDark(context)
      ? const [heroStartDark, heroEndDark]
      : const [heroStart, heroEnd];
  static Color backgroundOf(BuildContext context) =>
      _pick(context, background, backgroundDark);
  static Color surfaceElevatedOf(BuildContext context) =>
      _pick(context, surface, surfaceElevatedDark);
  static Color fillOf(BuildContext context) => _pick(context, fill, fillDark);
  static Color labelOf(BuildContext context) =>
      _pick(context, label, labelDark);
  static Color secondaryLabelOf(BuildContext context) =>
      _pick(context, secondaryLabel, secondaryLabelDark);
  static Color tertiaryLabelOf(BuildContext context) => tertiaryLabel;
  static Color separatorOf(BuildContext context) =>
      _pick(context, separator, separatorDark);
  static Color cardBorderOf(BuildContext context) =>
      _pick(context, cardBorder, cardBorderDark);
  static Color successOf(BuildContext context) =>
      _pick(context, successLight, successDark);
  static Color dangerOf(BuildContext context) =>
      _pick(context, dangerLight, dangerDark);
  static Color warningOf(BuildContext context) =>
      _pick(context, warningLight, warningDark);

  // Legacy helpers.
  static Color bgOf(BuildContext context) => backgroundOf(context);
  static Color surfaceOf(BuildContext context) =>
      _pick(context, surface, surfaceDarkBase);
  static Color raisedSurfaceOf(BuildContext context) =>
      surfaceElevatedOf(context);
  static Color inkOf(BuildContext context) => labelOf(context);
  static Color inkMutedOf(BuildContext context) => secondaryLabelOf(context);
  static Color inkFaintOf(BuildContext context) => secondaryLabelOf(context);
  static Color borderOf(BuildContext context) => cardBorderOf(context);
  static Color borderStrongOf(BuildContext context) =>
      _pick(context, separator, darkBorderStrong);

  /// Legacy: now the line/glyph colour ([tintOf]). Do not use as a fill.
  static Color brandOf(BuildContext context) => tintOf(context);
  static Color softBgOf(BuildContext context) =>
      _pick(context, softFill, surfaceElevatedDark);
}
