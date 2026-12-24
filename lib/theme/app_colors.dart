import 'package:flutter/material.dart';

/// Storely "Counter" palette: Storely yellow surfaces with ink text, ink for
/// text and selection, Google cool-grey neutrals, and WCAG-AA money colours.
///
/// Use the `...Of(context)` helpers so light and dark stay in sync.
class AppColors {
  // ---------------------------------------------------------------------------
  // "Counter" palette (UI/claude-designs/02-design-profile.md, section 3).
  // Raw scale. Prefer the role tokens and `...Of(context)` helpers below.
  // ---------------------------------------------------------------------------

  static const yellow50 = Color(0xFFFFF9E8);
  static const yellow100 = Color(0xFFFFF1C2);
  static const yellow300 = Color(0xFFFFD966);
  static const yellow500 = Color(0xFFFFC21A);
  static const yellow600 = Color(0xFFF0AE00);

  /// The only yellow allowed as text (on white or yellow-50).
  static const yellow800 = Color(0xFF6B4E00);

  static const ink900 = Color(0xFF16171B);
  static const ink700 = Color(0xFF3E4149);
  static const ink500 = Color(0xFF6C707A);
  static const ink300 = Color(0xFFB9BBC1);
  static const ink300Dark = Color(0xFF4A4E57);

  static const paper = Color(0xFFF8F9FA);
  static const line = Color(0xFFE8EAED);
  static const tonal = Color(0xFFF1F3F4);

  // ---------------------------------------------------------------------------
  // Selection & strong actions: ink in light, near-white in dark.
  // Selected chips, checkboxes, switches, focus rings, secondary dark buttons.
  // The yellow primary button uses [brandGold] (see the button themes).
  // ---------------------------------------------------------------------------

  static const accent = ink900;
  static const accentDark = Color(0xFFF3F4F6);
  static const onAccent = Color(0xFFFFFFFF);
  static const onAccentDark = ink900;

  /// Subtle tinted surface for selected chips, toggles, nav indicator and
  /// highlights (yellow-100), always with ink text.
  static const accentSoft = yellow100;
  static const accentSoftDark = Color(0xFF3A3220);
  static const onAccentSoft = ink900;
  static const onAccentSoftDark = yellow300;

  /// Links, active inline actions, and checkmarks.
  static const tint = ink900;
  static const tintDark = Color(0xFFE5E7EB);

  // ---------------------------------------------------------------------------
  // Brand yellow: primary buttons, hero, New Bill. Always with ink text.
  // ---------------------------------------------------------------------------

  static const brandGold = yellow500;
  static const brandGoldDark = yellow500;
  static const brandGoldDeep = yellow600;
  static const onBrandGold = ink900;

  static const brandGoldSoft = yellow50;
  static const brandGoldSoftDark = Color(0xFF2C2515);
  static const onBrandGoldSoft = yellow800;
  static const onBrandGoldSoftDark = yellow300;
  static const brandGoldBorder = yellow300;
  static const brandGoldBorderDark = Color(0xFF4B3E1D);

  /// Home hero card: flat Storely yellow with ink text, in both themes.
  static const heroStart = yellow500;
  static const heroEnd = yellow500;
  static const heroStartDark = yellow500;
  static const heroEndDark = yellow500;
  static const onHero = ink900;
  static const onHeroMuted = ink700;

  // ---------------------------------------------------------------------------
  // Storely AI only: its promo banners and Storely Biller. Nowhere else.
  // ---------------------------------------------------------------------------

  static const aiViolet = Color(0xFF5B3FD0);
  static const aiGradientStart = Color(0xFFF3F0FF);
  static const aiGradientEnd = Color(0xFFE9E6FF);
  static const aiVioletDark = Color(0xFFA99BFF);
  static const aiSoft = Color(0xFFF3F0FF);
  static const aiSoftDark = Color(0xFF2A2447);
  static const aiAvatar = [Color(0xFF7D60F5), Color(0xFF4E33C0)];
  static const aiAvatarDark = [Color(0xFF9A85FF), Color(0xFF6A4DE0)];

  // ---------------------------------------------------------------------------
  // Neutrals & surface hierarchy (Google cool grey)
  // ---------------------------------------------------------------------------

  static const background = paper;
  static const backgroundDark = Color(0xFF0F1115);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceDarkBase = Color(0xFF16181D);
  static const surfaceElevatedDark = Color(0xFF1B1E24);
  static const fill = tonal;
  static const fillDark = Color(0xFF22252C);
  static const softFill = tonal;
  static const softFillDark = Color(0xFF1B1E24);

  /// Neutral icon wells for standard list rows and actions.
  static const iconSurface = tonal;
  static const iconSurfaceDark = Color(0xFF22252C);
  static const iconGlyph = ink700;
  static const iconGlyphDark = Color(0xFFD1D5DB);

  static const label = ink900;
  static const labelDark = Color(0xFFF9FAFB);
  static const secondaryLabel = ink700;
  static const secondaryLabelDark = Color(0xFF9CA3AF);

  /// Tertiary text, placeholders, chevrons (4.8:1 on white).
  static const tertiaryLabel = ink500;
  static const tertiaryLabelDark = Color(0xFF6B7280);

  static const separator = line;
  static const separatorDark = Color(0xFF2A2E36);
  static const cardBorder = line;
  static const cardBorderDark = Color(0xFF2A2E36);

  /// Stronger dark-mode divider (outlined controls).
  static const separatorStrongDark = Color(0xFF3A3F49);

  // ---------------------------------------------------------------------------
  // Money & status (text-safe). Always pair with a word or icon.
  //   success: money in, paid, in stock
  //   danger:  they owe you, overdue
  //   info:    you owe them
  //   warning: stock risk, part paid
  // ---------------------------------------------------------------------------

  static const successLight = Color(0xFF11784A);
  static const successDark = Color(0xFF5CC98F);
  static const successSoft = Color(0xFFE5F4EC);
  static const successSoftDark = Color(0xFF16291F);

  static const dangerLight = Color(0xFFB93A2B);
  static const dangerDark = Color(0xFFF08A7B);
  static const dangerSoft = Color(0xFFFCECE8);
  static const dangerSoftDark = Color(0xFF33201D);

  static const infoLight = Color(0xFF2759B8);
  static const infoDark = Color(0xFF8AB0F5);
  static const infoSoft = Color(0xFFEAF0FB);
  static const infoSoftDark = Color(0xFF1B2537);

  static const warningLight = Color(0xFFA8500A);
  static const warningDark = Color(0xFFF5A55A);
  static const warningSoft = Color(0xFFFFF1E3);
  static const warningSoftDark = Color(0xFF33261A);

  // Status colours for const contexts (one value for both themes). Light-first;
  // prefer successOf / dangerOf / warningOf where a BuildContext is available.
  static const success = successLight;
  static const error = dangerLight;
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

  static Color aiVioletOf(BuildContext context) =>
      _pick(context, aiViolet, aiVioletDark);
  static Color aiSoftOf(BuildContext context) =>
      _pick(context, aiSoft, aiSoftDark);
  static List<Color> aiAvatarOf(BuildContext context) =>
      isDark(context) ? aiAvatarDark : aiAvatar;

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

  /// Colours of the My business cards, one per tool.
  static const toolGreen = Color(0xFF1FAF5A);
  static const toolBlue = Color(0xFF2F7BF6);
  static const toolViolet = Color(0xFF7C5CF5);
  static const toolTeal = Color(0xFF0E9F9A);
  static const toolPink = Color(0xFFF0477A);
  static const toolOrange = Color(0xFFF2811D);

  static Color cardBorderOf(BuildContext context) =>
      _pick(context, cardBorder, cardBorderDark);

  static Color successOf(BuildContext context) =>
      _pick(context, successLight, successDark);
  static Color dangerOf(BuildContext context) =>
      _pick(context, dangerLight, dangerDark);
  static Color warningOf(BuildContext context) =>
      _pick(context, warningLight, warningDark);
  static Color infoOf(BuildContext context) =>
      _pick(context, infoLight, infoDark);

  static Color successSoftOf(BuildContext context) =>
      _pick(context, successSoft, successSoftDark);
  static Color dangerSoftOf(BuildContext context) =>
      _pick(context, dangerSoft, dangerSoftDark);
  static Color warningSoftOf(BuildContext context) =>
      _pick(context, warningSoft, warningSoftDark);
  static Color infoSoftOf(BuildContext context) =>
      _pick(context, infoSoft, infoSoftDark);

  static Color ink300Of(BuildContext context) =>
      _pick(context, ink300, ink300Dark);

  // Six warm avatar tints (design §7.4). A name always gets the same tint.
  static const avatarTints = [
    Color(0xFFFFE7A3),
    Color(0xFFFAD9CF),
    Color(0xFFD6E6FA),
    Color(0xFFD7EEDD),
    Color(0xFFEADCF7),
    Color(0xFFF5E0C8),
  ];

  /// Avatar background for [name]: a warm tint in light mode, the soft
  /// fill in dark mode (text then uses [labelOf]).
  static Color avatarTintOf(BuildContext context, String name) {
    if (isDark(context)) return fillOf(context);
    final sum = name.runes.fold<int>(0, (a, c) => a + c);
    return avatarTints[sum % avatarTints.length];
  }
}
