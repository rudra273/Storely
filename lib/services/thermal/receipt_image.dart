import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:image/image.dart' as img;
import 'package:printing/printing.dart';

import '../../invoice/invoice_renderer.dart';
import '../../invoice/invoice_view.dart';
import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/shop_profile.dart';
import 'receipt_builder.dart';

/// Image-mode receipt for text a printer's Latin code page can't print
/// (Hindi, ₹): laid out as a receipt-width PDF with the bundled fonts,
/// rasterised at the printer's 203 dpi and sent as an ESC/POS image.
class ReceiptImage {
  /// Printable dots per line at 203 dpi.
  static int dots(ReceiptPaper paper) => paper == ReceiptPaper.mm58 ? 384 : 576;

  static Future<List<int>> build({
    required Bill bill,
    required ShopProfile? shop,
    required BillSettings settings,
    required ReceiptPaper paper,
    required CapabilityProfile profile,
  }) async {
    final pdfBytes = await receiptPdf(
      bill: bill,
      shop: shop,
      settings: settings,
      paper: paper,
    );
    final gen = Generator(paper.size, profile);
    final bytes = <int>[...gen.reset()];
    // One page per copy; each is printed and cut on its own.
    await for (final page in Printing.raster(pdfBytes, dpi: 203)) {
      final png = await page.toPng();
      var image = img.decodePng(png)!;
      if (image.width != dots(paper)) {
        image = img.copyResize(image, width: dots(paper));
      }
      bytes
        ..addAll(gen.imageRaster(image))
        ..addAll(gen.feed(3))
        ..addAll(gen.cut());
    }
    return bytes;
  }

  /// The receipt as a narrow PDF page (also usable for a preview), drawn
  /// by the thermal template chosen in Bill Settings.
  static Future<Uint8List> receiptPdf({
    required Bill bill,
    required ShopProfile? shop,
    required BillSettings settings,
    required ReceiptPaper paper,
  }) {
    final view = InvoiceView.build(
      bill: bill,
      shop: shop,
      settings: settings,
      paper: InvoicePaper.fromReceipt(paper),
    );
    return InvoiceRenderer.renderReceipt(view, paper);
  }
}
