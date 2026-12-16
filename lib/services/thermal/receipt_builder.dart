import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import '../../invoice/invoice_view.dart';
import '../../invoice/templates/invoice_template.dart';
import '../../invoice/templates/template_registry.dart';
import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/shop_profile.dart';

/// Thermal paper widths supported by the printer setup.
enum ReceiptPaper {
  mm58(PaperSize.mm58, 32),
  mm80(PaperSize.mm80, 48);

  final PaperSize size;

  /// Characters per line in the default font.
  final int columns;

  const ReceiptPaper(this.size, this.columns);
}

/// Builds ESC/POS bytes for a bill receipt in text mode.
///
/// Printer code pages are Latin-only, so text mode prints "Rs." for the
/// rupee sign; receipts with Hindi or other non-Latin text are printed as an
/// image instead (see [needsImageMode]). The layout itself lives in the
/// thermal templates (lib/invoice/templates/).
class ReceiptBuilder {
  /// True when any text on the receipt can't be printed in a Latin code page.
  static bool needsImageMode(
    Bill bill,
    ShopProfile? shop, [
    BillSettings? settings,
  ]) {
    final texts = [
      shop?.name,
      shop?.fullAddress,
      bill.customerName,
      bill.notes,
      bill.cancelReason,
      settings?.footerText,
      settings?.termsText,
      for (final item in bill.items) item.productName,
    ];
    return texts.any((text) => text != null && text.runes.any((r) => r > 0xFF));
  }

  /// ESC/POS bytes from the thermal template chosen in Bill Settings: one
  /// receipt (ending in a cut) per copy in [BillSettings.printCopies].
  static List<int> build({
    required Bill bill,
    required ShopProfile? shop,
    required BillSettings settings,
    required ReceiptPaper paper,
    required CapabilityProfile profile,
  }) {
    final view = InvoiceView.build(
      bill: bill,
      shop: shop,
      settings: settings,
      paper: InvoicePaper.fromReceipt(paper),
    );
    final template = InvoiceTemplates.thermal(settings.thermalTemplate);
    final spec = ThermalSpec.of(paper);
    return [
      for (final label in view.copies)
        ...template.buildEscPos(view.forCopy(label), spec, profile),
    ];
  }
}
