import 'advanced_gst_template.dart';
import 'advanced_thermal_template.dart';
import 'classic_template.dart';
import 'classic_thermal_template.dart';
import 'compact_template.dart';
import 'compact_thermal_template.dart';
import 'invoice_template.dart';
import 'modern_template.dart';
import 'simple_template.dart';
import 'simple_thermal_template.dart';
import 'tally_template.dart';

/// Every invoice design by id, in gallery order. Each template exposes
/// [PageTemplate.id], `displayName`, `description` and `usesThemeColor`
/// for the settings gallery. Ids are stored in bill_settings and must never
/// change. Unknown or retired ids fall back to Classic (pages) and Simple
/// (thermal), so a setting synced from a newer app version still prints.
class InvoiceTemplates {
  const InvoiceTemplates._();

  static const PageTemplate defaultPage = ClassicTemplate();
  static const ThermalTemplate defaultThermal = SimpleThermalTemplate();

  /// Page (A4/A5) templates: advanced_gst, tally, classic, modern, simple,
  /// compact.
  static const List<PageTemplate> pages = [
    AdvancedGstTemplate(),
    TallyTemplate(),
    defaultPage,
    ModernTemplate(),
    SimpleTemplate(),
    CompactTemplate(),
  ];

  /// Thermal (58/80 mm) styles: compact, advanced, simple, classic.
  static const List<ThermalTemplate> thermals = [
    CompactThermalTemplate(),
    AdvancedThermalTemplate(),
    defaultThermal,
    ClassicThermalTemplate(),
  ];

  static PageTemplate page(String? id) {
    for (final template in pages) {
      if (template.id == id) return template;
    }
    return defaultPage;
  }

  static ThermalTemplate thermal(String? id) {
    for (final template in thermals) {
      if (template.id == id) return template;
    }
    return defaultThermal;
  }
}
