import 'dart:typed_data';

import '../models/bill.dart';
import '../models/bill_settings.dart';
import '../models/shop_profile.dart';
import 'document_spec.dart';
import 'invoice_paper.dart';
import 'invoice_view_builder.dart';
import 'invoice_view_parts.dart';
import 'receipt_view.dart';

export 'document_spec.dart';
export 'invoice_view_parts.dart';
export 'invoice_paper.dart';
export 'receipt_view.dart';

/// Everything a template needs to draw one bill, resolved once from the bill,
/// the shop profile and the bill settings. Templates only read this: every
/// GST, B2B, place-of-supply, HSN, discount, total and payment rule lives in
/// the builders, never in layout code.
class InvoiceView {
  final DocumentSpec document;
  final InvoicePaper paper;
  final InvoiceStyle style;

  /// Number as printed ('INV/26-27/0042', or 'Bill #12' for a local number).
  final String number;

  /// Number exactly as stored (receipts print it as is).
  final String rawNumber;
  final DateTime createdAt;

  /// 'dd MMM yyyy, hh:mm a' and the compact 'dd MMM yy, hh:mm a'.
  final String dateText;
  final String dateTextShort;

  /// Shop name for document metadata and receipt headers ('Storely' if none).
  final String shopName;

  /// Show the title in the header (bill_settings.show_invoice_title).
  final bool showTitle;
  final Uint8List? logo;
  final Uint8List? signature;

  final InvoiceParty? seller;
  final InvoiceParty? buyer;
  final List<InvoiceField> meta;

  /// 'VOID' or 'VOID · reason' for a cancelled bill, else null.
  final String? voidLabel;

  final List<InvoiceColumn> columns;

  /// One row per bill line, one cell per [columns] entry.
  final List<List<String>> rows;

  final List<InvoiceTotalLine> totals;

  /// 'You saved ₹18.00 on MRP', when the customer saved against MRP.
  final String? mrpSavingText;
  final String? amountInWords;
  final InvoiceTable? hsnSummary;
  final InvoicePayment payment;
  final String? notes;
  final String? termsText;
  final String? footerText;

  /// The narrow receipt layout's own facts (thermal templates).
  final ReceiptView receipt;

  /// Ship-to block for a B2B bill (the buyer's name, address, GSTIN and
  /// state; bills hold no separate delivery address yet), else null.
  final InvoiceParty? consignee;

  /// The full GST item table (Advanced GST); null when GST is not shown.
  final InvoiceTaxTable? taxTable;

  /// One entry per copy to print (1 to 3): its label ('ORIGINAL FOR
  /// RECIPIENT'...) or null when copies are not labelled.
  final List<String?> copies;

  /// The label of the copy being drawn (see [forCopy]); null = none.
  final String? copyLabel;

  /// Print the small "by Storely" mark at the foot.
  final bool storelyMark;

  const InvoiceView({
    required this.document,
    required this.paper,
    required this.style,
    required this.number,
    required this.rawNumber,
    required this.createdAt,
    required this.dateText,
    required this.dateTextShort,
    required this.shopName,
    required this.showTitle,
    required this.logo,
    required this.signature,
    required this.seller,
    required this.buyer,
    required this.meta,
    required this.voidLabel,
    required this.columns,
    required this.rows,
    required this.totals,
    required this.mrpSavingText,
    required this.amountInWords,
    required this.hsnSummary,
    required this.payment,
    required this.notes,
    required this.termsText,
    required this.footerText,
    required this.receipt,
    this.consignee,
    this.taxTable,
    this.copies = const [null],
    this.copyLabel,
    this.storelyMark = true,
  });

  /// Builds the view. A credit note (stored negative) is printed positive.
  factory InvoiceView.build({
    required Bill bill,
    required ShopProfile? shop,
    BillSettings? settings,
    InvoicePaper? paper,

    /// Copies to print (1 to 3); null uses [BillSettings.printCopies].
    int? copies,
  }) => buildInvoiceView(
    bill: bill,
    shop: shop,
    settings: settings ?? BillSettings(),
    paper: paper,
    copies: copies,
  );

  bool get isVoid => voidLabel != null;

  /// The grand total line, when Bill Settings shows it.
  InvoiceTotalLine? get grandTotal {
    for (final line in totals) {
      if (line.style == InvoiceTotalStyle.grand) return line;
    }
    return null;
  }

  /// This view as copy [label] (printed at the top of that copy).
  InvoiceView forCopy(String? label) => InvoiceView(
    document: document,
    paper: paper,
    style: style,
    number: number,
    rawNumber: rawNumber,
    createdAt: createdAt,
    dateText: dateText,
    dateTextShort: dateTextShort,
    shopName: shopName,
    showTitle: showTitle,
    logo: logo,
    signature: signature,
    seller: seller,
    buyer: buyer,
    meta: meta,
    voidLabel: voidLabel,
    columns: columns,
    rows: rows,
    totals: totals,
    mrpSavingText: mrpSavingText,
    amountInWords: amountInWords,
    hsnSummary: hsnSummary,
    payment: payment,
    notes: notes,
    termsText: termsText,
    footerText: footerText,
    receipt: receipt,
    consignee: consignee,
    taxTable: taxTable,
    copies: copies,
    copyLabel: label,
    storelyMark: storelyMark,
  );

  /// The header row (logo and/or title) is drawn.
  bool get showHeader => showTitle || logo != null;
}

/// Which templates draw the bill and with what accent colour.
class InvoiceStyle {
  final String pageTemplateId;
  final String thermalTemplateId;

  /// 0xRRGGBB accent from bill_settings.theme_color; null = template default.
  final int? accentColor;

  const InvoiceStyle({
    required this.pageTemplateId,
    required this.thermalTemplateId,
    this.accentColor,
  });
}
