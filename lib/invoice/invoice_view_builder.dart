import '../models/bill.dart';
import '../models/bill_settings.dart';
import '../models/shop_profile.dart';
import '../utils/money.dart';
import 'builders/copies.dart';
import 'builders/item_rows.dart';
import 'builders/parties.dart';
import 'builders/payment.dart';
import 'builders/receipt.dart';
import 'builders/tax_table.dart';
import 'builders/totals.dart';
import 'invoice_format.dart';
import 'invoice_view.dart';

/// Resolves an [InvoiceView]. See [InvoiceView.build].
InvoiceView buildInvoiceView({
  required Bill bill,
  required ShopProfile? shop,
  required BillSettings settings,
  InvoicePaper? paper,
  int? copies,
}) {
  // A credit note is stored negative; print it with positive figures.
  if (bill.isCreditNote && bill.totalAmount < 0) bill = bill.negated();
  // GST visibility follows the bill's own data, not the shop's current
  // registration, so historical GST bills always show their tax breakdown.
  final hasGst = billHasGst(bill);
  final document = DocumentSpec.forBill(
    bill,
    settings: settings,
    shop: shop,
    billHasGst: hasGst,
  );
  final number = InvoiceFormat.displayNumber(bill);
  final reason = (bill.cancelReason ?? '').trim();
  final notes = (bill.notes ?? '').trim();
  final terms = settings.termsText.trim();
  final footer = settings.showFooterText ? settings.footerText.trim() : '';

  return InvoiceView(
    document: document,
    paper: paper ?? InvoicePaper.parse(settings.paperSize),
    style: InvoiceStyle(
      pageTemplateId: settings.invoiceTemplate,
      thermalTemplateId: settings.thermalTemplate,
      accentColor: settings.themeColorValue,
    ),
    number: number,
    rawNumber: bill.billNumber,
    createdAt: bill.createdAt,
    dateText: InvoiceFormat.longDate(bill.createdAt),
    dateTextShort: InvoiceFormat.shortDate(bill.createdAt),
    shopName: shop?.name ?? 'Storely',
    showTitle: settings.showInvoiceTitle,
    logo: settings.showShopLogo
        ? InvoiceFormat.image(settings.shopLogoBase64)
        : null,
    signature: settings.showDigitalSignature
        ? InvoiceFormat.image(settings.digitalSignatureBase64)
        : null,
    seller: sellerParty(shop, settings),
    buyer: buyerParty(bill, settings),
    meta: metaFields(
      bill,
      shop,
      settings,
      document: document,
      number: number,
      billHasGst: hasGst,
    ),
    voidLabel: bill.isCancelled
        ? (reason.isEmpty ? 'VOID' : 'VOID · $reason')
        : null,
    columns: itemColumns(bill, settings, billHasGst: hasGst),
    rows: itemRows(bill, settings, billHasGst: hasGst),
    totals: totalLines(bill, settings, billHasGst: hasGst),
    mrpSavingText: mrpSavingText(bill, document),
    amountInWords: settings.showAmountInWords
        ? amountInWords(bill.totalAmount)
        : null,
    hsnSummary: hasGst && settings.showGstBreakdown && settings.showHsnSummary
        ? hsnSummary(bill)
        : null,
    payment: paymentBlock(bill, shop, settings, document, number),
    notes: notes.isEmpty ? null : notes,
    termsText: terms.isEmpty ? null : terms,
    footerText: footer.isEmpty ? null : footer,
    receipt: receiptView(bill, shop, settings, document),
    consignee: consigneeParty(bill, settings),
    taxTable: taxTable(bill, settings, billHasGst: hasGst),
    copies: invoiceCopies(settings, copies: copies),
    storelyMark: settings.showStorelyMark,
  );
}

/// True when the bill carries any GST amounts (totals or any line).
bool billHasGst(Bill bill) {
  if (bill.cgstAmount > 0 ||
      bill.sgstAmount > 0 ||
      bill.igstAmount > 0 ||
      bill.cessAmount > 0) {
    return true;
  }
  return bill.items.any((item) => item.totalGst > 0);
}
