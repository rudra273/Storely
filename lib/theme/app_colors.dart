import 'package:flutter/material.dart';

/// Storely design palette: crisp neutral surfaces, deep slate primary actions,
/// restrained logo gold for brand touchpoints, and WCAG-AA semantic status tones.
///
/// Use the `...Of(context)` helpers so light and dark stay in sync.
class AppColors {
  // ---------------------------------------------------------------------------
  // Primary actions & selection (Deep Slate Ink in light, Crisp Light in dark)
  // ---------------------------------------------------------------------------

  static const accent = Color(0xFF1B2838);
  static const accentDark = Color(0xFFF3F4F6);
  static const onAccent = Color(0xFFFFFFFF);
  static const onAccentDark = Color(0xFF111827);

  /// Subtle tinted surface for selected chips, toggles, and active highlights.
  static const accentSoft = Color(0xFFE8ECF2);
  static const accentSoftDark = Color(0xFF252C37);
  static const onAccentSoft = Color(0xFF1B2838);
  static const onAccentSoftDark = Color(0xFFF3F4F6);

  /// Links, active inline actions, and checkmarks.
  static const tint = Color(0xFF1B2838);
  static const tintDark = Color(0xFFE5E7EB);

  // ---------------------------------------------------------------------------
  // Brand gold (Logo wordmark, center Scan/Bill POS button, subtle brand accents)
  // ---------------------------------------------------------------------------

  static const brandGold = Color(0xFFF2B630);
  static const brandGoldDark = Color(0xFFF5B82E);
  static const brandGoldDeep = Color(0xFFD99A12);
  static const onBrandGold = Color(0xFF111827);

  static const brandGoldSoft = Color(0xFFFEF7E0);
  static const brandGoldSoftDark = Color(0xFF2C2515);
  static const onBrandGoldSoft = Color(0xFF8A5A00);
  static const onBrandGoldSoftDark = Color(0xFFFCD34D);
  static const brandGoldBorder = Color(0xFFF3DC9B);
  static const brandGoldBorderDark = Color(0xFF4B3E1D);

  /// Home hero card gradient: authoritative deep slate in both themes.
  static const heroStart = Color(0xFF1B2838);
  static const heroEnd = Color(0xFF111827);
  static const heroStartDark = Color(0xFF1E2532);
  static const heroEndDark = Color(0xFF141923);

  // ---------------------------------------------------------------------------
  // Neutrals & surface hierarchy
  // ---------------------------------------------------------------------------

  static const background = Color(0xFFF6F7F9);
  static const backgroundDark = Color(0xFF0D0F12);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceDarkBase = Color(0xFF16191E);
  static const surfaceElevatedDark = Color(0xFF1F242C);
  static const fill = Color(0xFFEEF0F4);
  static const fillDark = Color(0xFF242A34);
  static const softFill = Color(0xFFF3F4F6);
  static const softFillDark = Color(0xFF20252E);

  /// Neutral icon wells for standard list rows and actions.
  static const iconSurface = Color(0xFFF1F3F6);
  static const iconSurfaceDark = Color(0xFF232933);
  static const iconGlyph = Color(0xFF374151);
  static const iconGlyphDark = Color(0xFFD1D5DB);

  static const label = Color(0xFF111827);
  static const labelDark = Color(0xFFF9FAFB);
  static const secondaryLabel = Color(0xFF596270);
  static const secondaryLabelDark = Color(0xFF9CA3AF);

  /// Decorative only (chevrons, disabled icons, subtle placeholders).
  static const tertiaryLabel = Color(0xFF94A3B8);
  static const tertiaryLabelDark = Color(0xFF6B7280);

  static const separator = Color(0xFFE5E7EB);
  static const separatorDark = Color(0xFF2A303B);
  static const cardBorder = Color(0xFFE5E7EB);
  static const cardBorderDark = Color(0xFF282E38);

  /// Stronger dark-mode divider (outlined controls).
  static const separatorStrongDark = Color(0xFF3A414F);

  // ---------------------------------------------------------------------------
  // Status (text-safe). Always pair with a word or icon.
  // ---------------------------------------------------------------------------

  static const successLight = Color(0xFF067647);
  static const successDark = Color(0xFF34D399);
  static const dangerLight = Color(0xFFB42318);
  static const dangerDark = Color(0xFFF87171);
  static const warningLight = Color(0xFFB45309);
  static const warningDark = Color(0xFFFBBF24);

  // Status colours shared by light and dark, for const contexts. Tuned to
  // read on both light canvas and dark surfaces; prefer successOf / dangerOf /
  // warningOf where a BuildContext is available.
  static const success = Color(0xFF15803D);
  static const error = Color(0xFFDC2626);
  static const warning = warningLight;

  // ---------------------------------------------------------------------------
  // Context helpers
  // ---------------------------------------------------------------------------

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color _pick(BuildContext context, Color light, Color dark) =>
      isDark(context) ? dark : light;

  static Color accentOf(BuildContext context) =>
      _pick(context, accent, accentDark);
  static Color onAccentOf(BuildContext context) =>
      _pick(context, onAccent, onAccentDark);
  static Color accentSoftOf(BuildContext context) =>
      _pick(context, accentSoft, accentSoftDark);
  static Color onAccentSoftOf(BuildContext context) =>
      _pick(context, onAccentSoft, onAccentSoftDark);
  static Color tintOf(BuildContext context) => _pick(context, tint, tintDark);

  static Color brandGoldOf(BuildContext context) =>
      _pick(context, brandGold, brandGoldDark);
  static Color brandGoldSoftOf(BuildContext context) =>
      _pick(context, brandGoldSoft, brandGoldSoftDark);
  static Color onBrandGoldSoftOf(BuildContext context) =>
      _pick(context, onBrandGoldSoft, onBrandGoldSoftDark);
  static Color brandGoldBorderOf(BuildContext context) =>
      _pick(context, brandGoldBorder, brandGoldBorderDark);

  static List<Color> heroGradientOf(BuildContext context) => isDark(context)
      ? const [heroStartDark, heroEndDark]
      : const [heroStart, heroEnd];

  static Color backgroundOf(BuildContext context) =>
      _pick(context, background, backgroundDark);
  static Color surfaceOf(BuildContext context) =>
      _pick(context, surface, surfaceDarkBase);
  static Color surfaceElevatedOf(BuildContext context) =>
      _pick(context, surface, surfaceElevatedDark);
  static Color fillOf(BuildContext context) => _pick(context, fill, fillDark);
  static Color softFillOf(BuildContext context) =>
      _pick(context, softFill, softFillDark);

  static Color iconSurfaceOf(BuildContext context) =>
      _pick(context, iconSurface, iconSurfaceDark);
  static Color iconGlyphOf(BuildContext context) =>
      _pick(context, iconGlyph, iconGlyphDark);

  static Color labelOf(BuildContext context) =>
      _pick(context, label, labelDark);
  static Color secondaryLabelOf(BuildContext context) =>
      _pick(context, secondaryLabel, secondaryLabelDark);
  static Color tertiaryLabelOf(BuildContext context) =>
      _pick(context, tertiaryLabel, tertiaryLabelDark);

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
}
