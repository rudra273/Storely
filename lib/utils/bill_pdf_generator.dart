import 'dart:typed_data';

import '../invoice/invoice_renderer.dart';
import '../invoice/invoice_view.dart';
import '../models/bill.dart';
import '../models/bill_settings.dart';
import '../models/shop_profile.dart';

/// Entry point for share/print: builds the bill's [InvoiceView] and renders
/// it with the template chosen in Bill Settings (see lib/invoice/).
class BillPdfGenerator {
  static Future<Uint8List> generate({
    required Bill bill,
    required ShopProfile? shop,
    BillSettings? settings,
    String? paperSizeOverride,
  }) {
    final billSettings = settings ?? BillSettings();
    final view = InvoiceView.build(
      bill: bill,
      shop: shop,
      settings: billSettings,
      paper: InvoicePaper.parse(paperSizeOverride ?? billSettings.paperSize),
    );
    return InvoiceRenderer.render(view);
  }

  static String filename(Bill bill) {
    final id = bill.billNumber.isNotEmpty ? bill.billNumber : 'bill-${bill.id}';
    final safe = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '-');
    return '$safe.pdf';
  }
}
