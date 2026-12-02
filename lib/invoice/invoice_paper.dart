import '../models/bill_settings.dart';
import '../services/thermal/receipt_builder.dart';

/// The paper an invoice is drawn for: a page (A4/A5) or a thermal roll.
enum InvoicePaper {
  a4(BillSettings.paperA4),
  a5(BillSettings.paperA5),
  mm80(BillSettings.paper80mm),
  mm58(BillSettings.paper58mm);

  /// The value stored in `bill_settings.paper_size`.
  final String setting;

  const InvoicePaper(this.setting);

  bool get isThermal => this == mm80 || this == mm58;

  /// Thermal roll width; null for page sizes.
  ReceiptPaper? get receiptPaper => switch (this) {
    mm80 => ReceiptPaper.mm80,
    mm58 => ReceiptPaper.mm58,
    _ => null,
  };

  /// Any unknown value prints on A4, as the generator always has.
  static InvoicePaper parse(String? value) {
    final text = value?.toLowerCase();
    for (final paper in values) {
      if (paper.setting == text) return paper;
    }
    return a4;
  }

  static InvoicePaper fromReceipt(ReceiptPaper paper) =>
      paper == ReceiptPaper.mm58 ? mm58 : mm80;
}
