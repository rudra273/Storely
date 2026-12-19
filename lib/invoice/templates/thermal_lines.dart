import '../../services/thermal/receipt_builder.dart';
import '../invoice_view.dart';

/// One printed line of a receipt. The compact, advanced and classic styles
/// describe their receipt once as these lines; the receipt PDF and the
/// ESC/POS text mode both draw the same list, so the shared slip and the
/// printed slip always match.
sealed class ThermalLine {
  const ThermalLine();
}

enum ThermalAlign { left, center, right }

class ThermalText extends ThermalLine {
  final String text;
  final ThermalAlign align;
  final bool bold;

  /// Double height (shop name, total).
  final bool large;

  const ThermalText(
    this.text, {
    this.align = ThermalAlign.left,
    this.bold = false,
    this.large = false,
  });
}

/// A cell [width] characters wide (0 = takes the rest of the line).
class ThermalCell {
  final String text;
  final int width;
  final ThermalAlign align;

  /// Sized to its text in the PDF (amounts beside a label never wrap);
  /// [width] still sets its text-mode width.
  final bool fit;

  const ThermalCell(
    this.text,
    this.width, {
    this.align = ThermalAlign.left,
    this.fit = false,
  });
}

/// Fixed-width columns; text too long for its cell wraps under itself.
class ThermalRow extends ThermalLine {
  final List<ThermalCell> cells;
  final bool bold;
  final bool large;

  const ThermalRow(this.cells, {this.bold = false, this.large = false});
}

class ThermalRule extends ThermalLine {
  const ThermalRule();
}

class ThermalLogo extends ThermalLine {
  const ThermalLogo();
}

class ThermalQr extends ThermalLine {
  final String data;

  const ThermalQr(this.data);
}

/// The logo and "by Storely" (text mode prints the words only).
class ThermalStorelyMark extends ThermalLine {
  const ThermalStorelyMark();
}

class ThermalGap extends ThermalLine {
  const ThermalGap();
}

/// Shared pieces the receipt styles are built from.
class ThermalKit {
  final InvoiceView view;
  final ReceiptPaper paper;

  const ThermalKit(this.view, this.paper);

  ReceiptView get r => view.receipt;

  /// Characters per line.
  int get width => paper.columns;

  bool get narrow => paper == ReceiptPaper.mm58;

  static String amount(double value) => value.toStringAsFixed(2);

  static String money(double value) =>
      '${value < 0 ? '-' : ''}₹${value.abs().toStringAsFixed(2)}';

  /// Label left, value right.
  ThermalRow pair(
    String label,
    String value, {
    bool bold = false,
    bool large = false,
  }) => ThermalRow(
    [
      ThermalCell(label, 0),
      ThermalCell(
        value,
        value.replaceAll('₹', 'Rs.').length + 1,
        align: ThermalAlign.right,
        fit: true,
      ),
    ],
    bold: bold,
    large: large,
  );

  /// Copy label, logo, shop name and lines, title, void mark.
  List<ThermalLine> header() => [
    if (view.copyLabel != null) ...[
      ThermalText(view.copyLabel!, align: ThermalAlign.center, bold: true),
      const ThermalGap(),
    ],
    if (view.logo != null) const ThermalLogo(),
    if (r.showShopName)
      ThermalText(
        view.shopName,
        align: ThermalAlign.center,
        bold: true,
        large: true,
      ),
    for (final line in r.visibleShopLines)
      ThermalText(line, align: ThermalAlign.center),
    const ThermalRule(),
    if (view.showTitle)
      ThermalText(r.title, align: ThermalAlign.center, bold: true),
    if (view.voidLabel != null)
      ThermalText(
        '*** ${view.voidLabel} ***',
        align: ThermalAlign.center,
        bold: true,
      ),
  ];

  /// Subtotal, total discount, tax added.
  List<ThermalLine> beforeTotal() => [
    if (r.subtotal != null) pair('Subtotal', money(r.subtotal!)),
    if (r.totalDiscount != null) pair('Discount', money(-r.totalDiscount!)),
    if (r.taxAdded != null) pair('GST', money(r.taxAdded!)),
  ];

  ThermalRow total() => pair('TOTAL', money(r.total), bold: true, large: true);

  /// MRP saving, payment lines, UPI QR, notes, terms and footer.
  List<ThermalLine> closing() => [
    if (r.mrpSaved != null)
      ThermalText(
        'You saved ${money(r.mrpSaved!)} on MRP',
        align: ThermalAlign.center,
        bold: true,
      ),
    for (final line in r.paymentLines)
      pair(line.label, money(line.amount), bold: line.bold),
    if (r.upi != null) ...[
      const ThermalGap(),
      ThermalQr(r.upi!.link),
      ThermalText(
        'Scan to pay ${money(r.upi!.amount)}',
        align: ThermalAlign.center,
        bold: true,
      ),
      ThermalText(r.upi!.upiId, align: ThermalAlign.center),
    ],
    if (view.notes != null) ...[
      const ThermalRule(),
      ThermalText('Notes: ${view.notes}'),
    ],
    if (view.termsText != null || view.footerText != null) const ThermalRule(),
    if (view.termsText != null)
      ThermalText(view.termsText!, align: ThermalAlign.center),
    if (view.footerText != null)
      ThermalText(view.footerText!, align: ThermalAlign.center, bold: true),
    if (view.storelyMark) const ThermalStorelyMark(),
  ];
}
