import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';

/// Colours for the newer page templates. Text is always [ink]/[muted]; the
/// theme colour only fills light bands ([tint]) and draws rules ([accent]),
/// so a bill stays readable printed in black and white or photocopied.
class PageTones {
  static const ink = PdfColor.fromInt(0xFF1F2328);
  static const muted = PdfColor.fromInt(0xFF5F6368);
  static const faint = PdfColor.fromInt(0xFF8A9096);
  static const rule = PdfColor.fromInt(0xFFB9BEC3);
  static const hairline = PdfColor.fromInt(0xFFDADDE0);
  static const panel = PdfColor.fromInt(0xFFF3F4F5);
  static const voidRed = PdfColor.fromInt(0xFFB3261E);

  /// Full theme colour (rules, bars).
  final PdfColor accent;

  /// Theme colour dark enough for text on white (titles).
  final PdfColor accentInk;

  /// Very light theme tint behind dark text (table header, bands).
  final PdfColor tint;

  /// Lighter still (zebra rows).
  final PdfColor wash;

  const PageTones._(this.accent, this.accentInk, this.tint, this.wash);

  /// Tones from the shop's colour, or [fallback] when it has none.
  factory PageTones.of(
    InvoiceTheme theme, {
    PdfColor fallback = const PdfColor.fromInt(0xFF37474F),
  }) {
    final accent = theme.accent ?? fallback;
    final light = accent.luminance > 0.35;
    return PageTones._(
      accent,
      light ? _mix(accent, PdfColors.black, 0.45) : accent,
      _mix(accent, PdfColors.white, 0.86),
      _mix(accent, PdfColors.white, 0.95),
    );
  }

  static PdfColor _mix(PdfColor a, PdfColor b, double t) => PdfColor(
    a.red + (b.red - a.red) * t,
    a.green + (b.green - a.green) * t,
    a.blue + (b.blue - a.blue) * t,
  );
}

/// Type scale and the blocks every newer page template shares.
class PageKit {
  final InvoiceView view;
  final PageSpec spec;
  final PageTones tones;

  /// Multiplier on every size (A5 is smaller).
  final double scale;

  PageKit(this.view, this.spec, this.tones, {double? scale})
    : scale = scale ?? spec.fontScale;

  bool get compact => spec.compact;

  double size(double points) => points * scale;

  pw.TextStyle text(
    double points, {
    bool bold = false,
    PdfColor color = PageTones.ink,
    double? spacing,
    double? height,
  }) => pw.TextStyle(
    fontSize: size(points),
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
    color: color,
    letterSpacing: spacing,
    lineSpacing: height,
  );

  /// Small upper-case label ('BILL TO').
  pw.Widget label(String value, {PdfColor color = PageTones.muted}) => pw.Text(
    value.toUpperCase(),
    style: text(6.8, bold: true, color: color, spacing: 0.6),
  );

  static pw.MemoryImage? image(Uint8List? bytes) {
    if (bytes == null) return null;
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      return null;
    }
  }

  pw.Widget logo(double side) {
    final image = PageKit.image(view.logo);
    if (image == null) return pw.SizedBox();
    return pw.SizedBox(
      width: size(side),
      height: size(side),
      child: pw.Image(image, fit: pw.BoxFit.contain),
    );
  }

  /// 'ORIGINAL FOR RECIPIENT' at the top right of a copy.
  pw.Widget copyLabel() {
    final label = view.copyLabel;
    if (label == null) return pw.SizedBox();
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: size(4)),
      child: pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          label,
          style: text(7, bold: true, color: PageTones.muted, spacing: 0.8),
        ),
      ),
    );
  }

  pw.Widget voidBanner() {
    final label = view.voidLabel;
    if (label == null) return pw.SizedBox();
    return pw.Container(
      width: double.infinity,
      margin: pw.EdgeInsets.symmetric(vertical: size(6)),
      padding: pw.EdgeInsets.symmetric(vertical: size(4)),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PageTones.voidRed, width: 1.2),
      ),
      child: pw.Text(
        label,
        textAlign: pw.TextAlign.center,
        style: text(10, bold: true, color: PageTones.voidRed, spacing: 1),
      ),
    );
  }

  /// Document title with the composition legend under it, when any.
  pw.Widget title({
    double points = 15,
    PdfColor? color,
    pw.CrossAxisAlignment align = pw.CrossAxisAlignment.start,
  }) {
    if (!view.showTitle) return pw.SizedBox();
    final legend = view.document.legend;
    return pw.Column(
      crossAxisAlignment: align,
      children: [
        pw.Text(
          view.document.title,
          style: text(points, bold: true, color: color ?? tones.accentInk),
        ),
        if (legend != null)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: size(2)),
            child: pw.Text(legend, style: text(7, color: PageTones.muted)),
          ),
      ],
    );
  }

  /// A party block: heading label, name in bold, then detail lines.
  pw.Widget party(
    InvoiceParty party, {
    String? heading,
    double nameSize = 9.5,
  }) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        label(heading ?? party.heading),
        pw.SizedBox(height: size(3)),
        if (party.name != null)
          pw.Text(party.name!, style: text(nameSize, bold: true)),
        for (final line in party.details)
          pw.Padding(
            padding: pw.EdgeInsets.only(top: size(1)),
            child: pw.Text(line, style: text(8, color: PageTones.ink)),
          ),
      ],
    );
  }

  /// Meta fields as label / value rows (the compact date on A5).
  pw.Widget metaRows({double labelWidth = 70}) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final field in view.meta)
          pw.Padding(
            padding: pw.EdgeInsets.symmetric(vertical: size(1)),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.SizedBox(
                  width: size(labelWidth),
                  child: pw.Text(
                    field.label,
                    style: text(7.8, color: PageTones.muted),
                  ),
                ),
                pw.Expanded(
                  child: pw.Text(
                    metaValue(field),
                    style: text(
                      7.8,
                      bold: field.kind == InvoiceFieldKind.number,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String metaValue(InvoiceField field) =>
      compact && field.kind == InvoiceFieldKind.date
      ? view.dateTextShort
      : field.value;
}
