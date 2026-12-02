import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../services/thermal/receipt_builder.dart';
import '../invoice_view.dart';

/// Page geometry for a page template: A4, or the smaller A5 version.
class PageSpec {
  final PdfPageFormat format;
  final double margin;

  /// Smaller type and tighter cells (A5).
  final bool compact;

  /// Type scale relative to A4, for templates that scale text by it.
  final double fontScale;

  const PageSpec({
    required this.format,
    required this.margin,
    required this.compact,
    required this.fontScale,
  });

  static const a4 = PageSpec(
    format: PdfPageFormat.a4,
    margin: 28,
    compact: false,
    fontScale: 1,
  );

  static const a5 = PageSpec(
    format: PdfPageFormat.a5,
    margin: 18,
    compact: true,
    fontScale: 0.85,
  );

  static PageSpec of(InvoicePaper paper) => paper == InvoicePaper.a5 ? a5 : a4;
}

/// Roll geometry for a thermal template.
class ThermalSpec {
  final ReceiptPaper paper;

  /// Printable width in millimetres.
  final double widthMm;
  final double marginMm;

  /// Base font size in points for the receipt PDF.
  final double fontSize;

  const ThermalSpec({
    required this.paper,
    required this.widthMm,
    required this.marginMm,
    required this.fontSize,
  });

  static const mm58 = ThermalSpec(
    paper: ReceiptPaper.mm58,
    widthMm: 48,
    marginMm: 1.5,
    fontSize: 7.5,
  );

  static const mm80 = ThermalSpec(
    paper: ReceiptPaper.mm80,
    widthMm: 72,
    marginMm: 1.5,
    fontSize: 9,
  );

  static ThermalSpec of(ReceiptPaper paper) =>
      paper == ReceiptPaper.mm58 ? mm58 : mm80;

  PdfPageFormat get format => PdfPageFormat(
    widthMm * PdfPageFormat.mm,
    double.infinity,
    marginAll: marginMm * PdfPageFormat.mm,
  );
}

/// Colours a template may take from the shop's theme colour.
class InvoiceTheme {
  /// The shop's accent, or null to keep the template's own colours.
  final PdfColor? accent;

  const InvoiceTheme({this.accent});

  factory InvoiceTheme.of(InvoiceView view) {
    final rgb = view.style.accentColor;
    return InvoiceTheme(
      accent: rgb == null ? null : PdfColor.fromInt(0xFF000000 | rgb),
    );
  }
}

/// An A4/A5 invoice design. Draws an [InvoiceView]; holds no billing rules.
abstract class PageTemplate {
  const PageTemplate();

  /// Stable id stored in bill_settings.invoice_template.
  String get id;
  String get displayName;

  /// One line for the template gallery.
  String get description;

  /// The shop's theme colour is used for bands and accents (false: the
  /// template stays black and grey and tints the title at most).
  bool get usesThemeColor;

  pw.Page buildPage(InvoiceView view, PageSpec spec, InvoiceTheme theme);
}

/// A 58/80 mm receipt style: the receipt PDF (shared, previewed, or printed
/// as an image) and the matching ESC/POS text-mode bytes.
abstract class ThermalTemplate {
  const ThermalTemplate();

  /// Stable id stored in bill_settings.thermal_template.
  String get id;
  String get displayName;

  /// One line for the template gallery.
  String get description;

  /// Receipts are monochrome: thermal styles never use the theme colour.
  bool get usesThemeColor => false;

  pw.Page buildPage(InvoiceView view, ThermalSpec spec);

  List<int> buildEscPos(
    InvoiceView view,
    ThermalSpec spec,
    CapabilityProfile profile,
  );
}
