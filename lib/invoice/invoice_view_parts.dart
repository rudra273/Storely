// The value types an [InvoiceView] is made of.

/// A seller or buyer block: heading plus visible, non-empty lines.
class InvoiceParty {
  final String heading;
  final List<String> lines;

  /// The first line is the party's name (its show-name switch is on).
  final bool hasName;

  const InvoiceParty(this.heading, this.lines, {this.hasName = false});

  /// The name line, when shown.
  String? get name => hasName ? lines.first : null;

  /// Every line after the name.
  List<String> get details => hasName ? lines.sublist(1) : lines;
}

enum InvoiceFieldKind {
  number,
  againstInvoice,
  date,
  placeOfSupply,
  supplyType,
  taxMode,
}

/// One labelled value in the invoice details strip.
class InvoiceField {
  final InvoiceFieldKind kind;
  final String label;
  final String value;

  const InvoiceField(this.kind, this.label, this.value);
}

enum InvoiceColumnKind {
  serial,
  item,
  hsn,
  quantity,
  mrp,
  rate,
  discount,
  gstPercent,
  gstAmount,
  amount,
  // Tax-invoice table only (see [InvoiceTaxTable]).
  unit,
  taxable,
  cgst,
  sgst,
  igst,
  cess,
}

class InvoiceColumn {
  final InvoiceColumnKind kind;
  final String label;

  const InvoiceColumn(this.kind, this.label);
}

enum InvoiceTotalStyle { normal, muted, grand }

/// What a total line is, so a template can pick lines (Tally adds only the
/// taxes and round off under its taxable item amounts).
enum InvoiceTotalKind {
  subtotal,
  discount,
  taxable,
  cgst,
  sgst,
  igst,
  cess,
  gstTotal,
  roundOff,
  grand,
}

class InvoiceTotalLine {
  final String label;
  final double amount;

  /// [amount] formatted in rupees.
  final String text;
  final InvoiceTotalStyle style;
  final InvoiceTotalKind kind;

  const InvoiceTotalLine(
    this.label,
    this.amount,
    this.text, {
    this.style = InvoiceTotalStyle.normal,
    this.kind = InvoiceTotalKind.subtotal,
  });
}

/// A small table of strings (the HSN/SAC summary).
class InvoiceTable {
  final List<String> headers;
  final List<List<String>> rows;

  const InvoiceTable(this.headers, this.rows);
}

/// The full GST tax-invoice item table: [columns] and one row of cells per
/// bill line, with each tax amount's rate below it and a totals row.
class InvoiceTaxTable {
  final List<InvoiceColumn> columns;
  final List<List<String>> rows;

  /// Same shape as [rows]: the rate printed under a tax amount ('9%'),
  /// null for other cells or when GST % is hidden.
  final List<List<String?>> rates;

  /// 'Total' under the item column, sums under value columns, '' elsewhere.
  final List<String> totals;

  const InvoiceTaxTable({
    required this.columns,
    required this.rows,
    required this.rates,
    required this.totals,
  });
}

class InvoiceKeyValue {
  final String label;
  final String value;
  final bool bold;

  const InvoiceKeyValue(this.label, this.value, {this.bold = false});
}

/// A UPI collect QR for the balance due.
class InvoiceUpi {
  final String upiId;
  final String link;
  final double amount;

  /// 'Scan to pay ₹500.00'.
  final String caption;

  const InvoiceUpi({
    required this.upiId,
    required this.link,
    required this.amount,
    required this.caption,
  });
}

/// Paid / balance due with bank details and UPI (an invoice), or how a
/// credit note was settled ([DocumentSpec.showsBalance] false).
class InvoicePayment {
  final List<InvoiceKeyValue> lines;
  final String? bankDetails;
  final InvoiceUpi? upi;

  const InvoicePayment({required this.lines, this.bankDetails, this.upi});

  bool get isEmpty => lines.isEmpty && bankDetails == null && upi == null;
}
