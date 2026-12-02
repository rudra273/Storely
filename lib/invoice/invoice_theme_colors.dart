/// A preset theme colour for invoices (bill_settings.theme_color).
///
/// Templates use the colour only for bands, rules and the title; text stays
/// dark, so every preset prints and photocopies cleanly in black and white.
class InvoiceThemeColor {
  /// Stable id ('amber', 'navy'...).
  final String id;
  final String name;

  /// 0xRRGGBB.
  final int rgb;

  const InvoiceThemeColor(this.id, this.name, this.rgb);

  /// '#RRGGBB' as stored in bill_settings.theme_color.
  String get hex => '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

  /// 0xAARRGGBB, opaque (for a Flutter `Color`).
  int get argb => 0xFF000000 | rgb;
}

/// The preset theme colours offered in Bill Settings. A custom hex is also
/// allowed; null (no colour) keeps each template's own neutral colours.
class InvoiceThemeColors {
  const InvoiceThemeColors._();

  static const amber = InvoiceThemeColor('amber', 'Storely amber', 0xF5A623);
  static const navy = InvoiceThemeColor('navy', 'Navy', 0x1F3A5F);
  static const green = InvoiceThemeColor('green', 'Green', 0x2E7D32);
  static const teal = InvoiceThemeColor('teal', 'Teal', 0x00796B);
  static const maroon = InvoiceThemeColor('maroon', 'Maroon', 0x7B1E2B);
  static const purple = InvoiceThemeColor('purple', 'Purple', 0x5B3E8C);
  static const grey = InvoiceThemeColor('grey', 'Grey', 0x5F6B73);
  static const black = InvoiceThemeColor('black', 'Black', 0x212121);

  static const List<InvoiceThemeColor> presets = [
    amber,
    navy,
    green,
    teal,
    maroon,
    purple,
    grey,
    black,
  ];

  /// The preset with this '#RRGGBB' (any case), or null for a custom colour.
  static InvoiceThemeColor? byHex(String? hex) {
    final text = hex?.trim().toUpperCase();
    for (final preset in presets) {
      if (preset.hex == text) return preset;
    }
    return null;
  }
}
