import '../models/bill.dart';
import '../models/bill_settings.dart';
import '../models/shop_profile.dart';

/// What kind of document is printed. Later: estimate, delivery challan...
enum DocumentType { invoice, billOfSupply, creditNote }

/// The document being printed and which of its blocks apply, so templates
/// draw any document type the same way instead of special-casing one.
class DocumentSpec {
  final DocumentType type;

  /// Heading at the top: TAX INVOICE, BILL OF SUPPLY, BILL, CREDIT NOTE, or
  /// the shop's custom title.
  final String title;

  /// Label for the document number ('Invoice No', 'Credit Note No').
  final String numberLabel;

  /// Legend a composition dealer must print under the title (CGST Rule 49).
  final String? legend;

  /// Number of the invoice a credit note reverses.
  final String? againstNumber;

  /// Payment block: true = paid / balance due (+ UPI to collect);
  /// false = how the amount was settled (refund or adjustment).
  final bool showsBalance;

  /// 'You saved ... on MRP' applies to sales, not returns.
  final bool showsMrpSaving;

  const DocumentSpec({
    required this.type,
    required this.title,
    required this.numberLabel,
    this.legend,
    this.againstNumber,
    this.showsBalance = true,
    this.showsMrpSaving = true,
  });

  factory DocumentSpec.forBill(
    Bill bill, {
    required BillSettings settings,
    required ShopProfile? shop,
    required bool billHasGst,
  }) {
    final scheme = shop?.gstScheme ?? GstScheme.unregistered;
    if (bill.isCreditNote) {
      return DocumentSpec(
        type: DocumentType.creditNote,
        title: 'CREDIT NOTE',
        numberLabel: 'Credit Note No',
        againstNumber: bill.originalBillNumber,
        showsBalance: false,
        showsMrpSaving: false,
      );
    }
    return DocumentSpec(
      type: !billHasGst && scheme != GstScheme.unregistered
          ? DocumentType.billOfSupply
          : DocumentType.invoice,
      title: settings.documentTitle(billHasGst: billHasGst, gstScheme: scheme),
      numberLabel: 'Invoice No',
      legend: scheme == GstScheme.composition && !billHasGst
          ? GstScheme.compositionLegend
          : null,
    );
  }

  bool get isCreditNote => type == DocumentType.creditNote;
}
