import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../services/thermal/receipt_builder.dart';
import 'invoice_template.dart';
import 'storely_mark.dart';
import 'thermal_lines.dart';

/// Draws [lines] as a receipt-width PDF page.
pw.Page thermalPdfPage(
  List<ThermalLine> lines,
  ThermalSpec spec, {
  Uint8List? logo,
}) {
  final base = spec.fontSize;
  pw.TextStyle style(bool bold, bool large) => pw.TextStyle(
    fontSize: large ? base * 1.4 : base,
    fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
  );
  pw.TextAlign align(ThermalAlign a) => switch (a) {
    ThermalAlign.left => pw.TextAlign.left,
    ThermalAlign.center => pw.TextAlign.center,
    ThermalAlign.right => pw.TextAlign.right,
  };
  pw.MemoryImage? logoImage;
  try {
    logoImage = logo == null ? null : pw.MemoryImage(logo);
  } catch (_) {
    logoImage = null;
  }
  final qrSize = spec.widthMm * 0.55 * PdfPageFormat.mm;

  pw.Widget draw(ThermalLine line) => switch (line) {
    ThermalText(:final text, align: final a, :final bold, :final large) =>
      pw.Text(text, textAlign: align(a), style: style(bold, large)),
    ThermalRow(:final cells, :final bold, :final large) => pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        for (final cell in cells)
          if (cell.fit) ...[
            pw.SizedBox(width: 4),
            pw.Text(cell.text, style: style(bold, large)),
          ] else
            pw.Expanded(
              flex: cell.width == 0 ? _rest(cells, spec) : cell.width,
              child: pw.Text(
                cell.text,
                textAlign: align(cell.align),
                style: style(bold, large),
              ),
            ),
      ],
    ),
    ThermalRule() => pw.Divider(height: 6, thickness: 0.6),
    ThermalGap() => pw.SizedBox(height: base * 0.5),
    ThermalStorelyMark() => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 4),
      child: storelyMark(base * 1.1, color: PdfColors.black),
    ),
    ThermalLogo() =>
      logoImage == null
          ? pw.SizedBox()
          : pw.Center(
              child: pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 2),
                child: pw.Image(
                  logoImage,
                  width: spec.widthMm * 0.4 * PdfPageFormat.mm,
                  height: spec.widthMm * 0.25 * PdfPageFormat.mm,
                  fit: pw.BoxFit.contain,
                ),
              ),
            ),
    ThermalQr(:final data) => pw.Center(
      child: pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 2),
        child: pw.BarcodeWidget(
          barcode: pw.Barcode.qrCode(),
          data: data,
          width: qrSize,
          height: qrSize,
        ),
      ),
    ),
  };

  return pw.Page(
    pageFormat: spec.format,
    build: (_) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [for (final line in lines) draw(line)],
    ),
  );
}

int _rest(List<ThermalCell> cells, ThermalSpec spec) {
  final used = cells.fold<int>(0, (sum, c) => sum + (c.fit ? 0 : c.width));
  return (spec.paper.columns - used).clamp(1, spec.paper.columns);
}

/// Draws [lines] as ESC/POS text-mode bytes (Latin only: ₹ prints as Rs.).
List<int> thermalEscPos(
  List<ThermalLine> lines,
  ThermalSpec spec,
  CapabilityProfile profile, {
  Uint8List? logo,
}) {
  final gen = Generator(spec.paper.size, profile);
  final width = spec.paper.columns;
  final bytes = <int>[...gen.reset()];
  PosAlign posAlign(ThermalAlign a) => switch (a) {
    ThermalAlign.left => PosAlign.left,
    ThermalAlign.center => PosAlign.center,
    ThermalAlign.right => PosAlign.right,
  };
  for (final line in lines) {
    switch (line) {
      case ThermalText(:final text, :final align, :final bold, :final large):
        bytes.addAll(
          gen.text(
            thermalLatin(text),
            styles: PosStyles(
              align: posAlign(align),
              bold: bold,
              height: large ? PosTextSize.size2 : PosTextSize.size1,
            ),
          ),
        );
      case ThermalRow(:final cells, :final bold, :final large):
        for (final text in thermalRowText(cells, width)) {
          bytes.addAll(
            gen.text(
              text,
              styles: PosStyles(
                bold: bold,
                height: large ? PosTextSize.size2 : PosTextSize.size1,
              ),
            ),
          );
        }
      case ThermalRule():
        bytes.addAll(gen.hr());
      case ThermalGap():
        bytes.addAll(gen.feed(1));
      case ThermalStorelyMark():
        bytes.addAll(
          gen.text(
            storelyMarkText,
            styles: const PosStyles(align: PosAlign.center),
          ),
        );
      case ThermalLogo():
        final image = _logoRaster(logo, spec.paper);
        if (image != null) bytes.addAll(gen.imageRaster(image));
      case ThermalQr(:final data):
        bytes.addAll(
          gen.qrcode(
            data,
            size: spec.paper == ReceiptPaper.mm58 ? QRSize.size5 : QRSize.size6,
          ),
        );
    }
  }
  bytes.addAll(gen.feed(3));
  bytes.addAll(gen.cut());
  return bytes;
}

/// A row as fixed-width text lines; long cells wrap under themselves.
List<String> thermalRowText(List<ThermalCell> cells, int width) {
  final used = cells.fold<int>(0, (sum, c) => sum + c.width);
  final widths = [
    for (final c in cells)
      c.width == 0 ? (width - used).clamp(1, width) : c.width,
  ];
  final wrapped = [
    for (final (i, c) in cells.indexed) _wrap(thermalLatin(c.text), widths[i]),
  ];
  final height = wrapped.fold<int>(1, (h, w) => w.length > h ? w.length : h);
  return [
    for (var line = 0; line < height; line++)
      [
        for (final (i, c) in cells.indexed)
          _pad(
            line < wrapped[i].length ? wrapped[i][line] : '',
            widths[i],
            c.align,
          ),
      ].join().trimRight(),
  ];
}

String _pad(String text, int width, ThermalAlign align) => switch (align) {
  ThermalAlign.right => text.padLeft(width),
  ThermalAlign.center =>
    text.padLeft((width + text.length) ~/ 2).padRight(width),
  ThermalAlign.left => text.padRight(width),
};

List<String> _wrap(String text, int width) {
  final out = <String>[];
  var current = '';
  for (final word in text.split(' ')) {
    var rest = word;
    while (rest.length > width) {
      if (current.isNotEmpty) {
        out.add(current);
        current = '';
      }
      out.add(rest.substring(0, width));
      rest = rest.substring(width);
    }
    if (current.isEmpty) {
      current = rest;
    } else if (current.length + 1 + rest.length <= width) {
      current = '$current $rest';
    } else {
      out.add(current);
      current = rest;
    }
  }
  out.add(current);
  return out;
}

/// Text mode prints Latin only: ₹ becomes 'Rs.', anything else non-Latin
/// '?' (receipts with Hindi names print as an image instead).
String thermalLatin(String text) => String.fromCharCodes(
  text.replaceAll('₹', 'Rs.').runes.map((r) => r > 0xFF ? 0x3F : r),
);

/// The logo as a greyscale raster 40% of the printable width.
img.Image? _logoRaster(Uint8List? bytes, ReceiptPaper paper) {
  if (bytes == null) return null;
  try {
    final decoded = img.decodeImage(bytes);
    if (decoded == null) return null;
    final dots = paper == ReceiptPaper.mm58 ? 384 : 576;
    // A width divisible by 8: the raster command packs 8 dots per byte.
    // Height is capped at 120 dots (15 mm) so a tall logo stays small.
    final byHeight = decoded.width * 120 / decoded.height;
    final width = (byHeight < dots * 0.4 ? byHeight : dots * 0.4).floor();
    final target = width < 8 ? 8 : width ~/ 8 * 8;
    var image = img.copyResize(decoded, width: target);
    // Flatten transparency onto white so it prints as background.
    final flat = img.Image(width: image.width, height: image.height);
    img.fill(flat, color: img.ColorRgb8(255, 255, 255));
    img.compositeImage(flat, image);
    image = img.grayscale(flat);
    return image;
  } catch (_) {
    return null;
  }
}
