import 'package:flutter_test/flutter_test.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/sample_invoice.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/utils/money.dart';

import '../support/invoice_baseline_samples.dart';

InvoiceBaselineCase _case(String name) =>
    invoiceBaselineCases().firstWhere((c) => c.name == name);

InvoiceView _view(String name, {BillSettings? settings, InvoicePaper? paper}) {
  final c = _case(name);
  return InvoiceView.build(
    bill: c.bill,
    shop: c.shop,
    settings: settings ?? c.settings,
    paper: paper,
  );
}

List<String> _labels(InvoiceView v) => [for (final t in v.totals) t.label];
String _meta(InvoiceView v, InvoiceFieldKind kind) =>
    v.meta.firstWhere((f) => f.kind == kind).value;

void main() {
  group('GST intra-state', () {
    final view = _view('gst_intra_default');

    test('is a tax invoice supplied within the state', () {
      expect(view.document.type, DocumentType.invoice);
      expect(view.document.title, 'TAX INVOICE');
      expect(_meta(view, InvoiceFieldKind.supplyType), 'Intra-state');
      expect(_meta(view, InvoiceFieldKind.taxMode), 'Prices incl. GST');
    });

    test('totals split CGST and SGST and end with the grand total', () {
      expect(_labels(view), [
        'Discount (5%) on ₹1,260.00',
        'Taxable Amount',
        'CGST',
        'SGST',
        'GST Total',
        'Grand total',
      ]);
      expect(view.totals.first.style, InvoiceTotalStyle.muted);
      expect(view.totals.first.amount, -63);
      expect(view.totals.last.style, InvoiceTotalStyle.grand);
      expect(view.totals.last.text, rupees(1197));
    });

    test('item columns show HSN, line discount, GST rate and amount', () {
      expect(
        [for (final c in view.columns) c.label],
        [
          '#',
          'Item',
          'HSN',
          'Qty',
          'MRP',
          'Rate',
          'Disc.',
          'GST %',
          'GST',
          'Amount',
        ],
      );
      final rice = view.rows.first;
      expect(rice[1], 'Basmati Rice 5kg');
      expect(rice[3], '1 bag');
      expect(rice[6], '₹52.50 (10%)');
      expect(view.rows[2][6], '₹10.00');
      expect(view.rows[1][6], '-');
      expect(rice[7], '5%');
    });

    test('HSN summary groups by HSN and rate with CGST/SGST', () {
      final hsn = view.hsnSummary!;
      expect(hsn.headers, [
        'HSN/SAC',
        'Taxable',
        'Rate',
        'CGST',
        'SGST',
        'Total Tax',
      ]);
      expect([for (final r in hsn.rows) r.first], ['1006', '1512', '3402']);
      final oil = hsn.rows[1];
      expect(oil[1], rupees(379));
      expect(oil[3], rupees(9.5));
      expect(oil[4], rupees(9.5));
    });

    test('payment block has paid, balance, bank and a UPI QR', () {
      final full = _view('gst_intra_full');
      expect(full.payment.lines.map((l) => l.label), ['Paid', 'Balance due']);
      expect(full.payment.lines.first.value, '${rupees(500)} (UPI)');
      expect(full.payment.lines.last.bold, isTrue);
      expect(full.payment.bankDetails, contains('IFSC'));
      expect(full.payment.upi!.amount, 697);
      expect(full.payment.upi!.link, contains('sharma%40okaxis'));
      expect(full.mrpSavingText, 'You saved ${rupees(35)} on MRP');
      expect(full.amountInWords, amountInWords(1197));
      expect(full.notes, 'Deliver after 5 pm');
      expect(full.logo, isNotNull);
      expect(full.signature, isNotNull);
    });
  });

  group('IGST inter-state B2B', () {
    final view = _view('igst_b2b');

    test('reads inter-state with the buyer state as place of supply', () {
      expect(_meta(view, InvoiceFieldKind.supplyType), 'Inter-state');
      expect(
        _meta(view, InvoiceFieldKind.placeOfSupply),
        contains('Karnataka'),
      );
      expect(_meta(view, InvoiceFieldKind.taxMode), 'Prices excl. GST');
    });

    test('totals show IGST, cess and round off', () {
      expect(_labels(view), [
        'Discount (₹100.00 off) on ₹2,000.00',
        'Taxable Amount',
        'IGST',
        'Cess',
        'GST Total',
        'Round off',
        'Grand total',
      ]);
      final roundOff = view.totals.firstWhere((t) => t.label == 'Round off');
      expect(roundOff.amount, -0.4);
    });

    test('HSN summary uses IGST and cess columns', () {
      expect(view.hsnSummary!.headers, [
        'HSN/SAC',
        'Taxable',
        'Rate',
        'IGST',
        'Cess',
        'Total Tax',
      ]);
    });

    test('buyer is named by GST legal name with trade name and contact', () {
      expect(view.buyer!.heading, 'Buyer / Bill To');
      expect(view.buyer!.lines, [
        'Mohan Enterprises Pvt Ltd',
        'Trade Name: Mohan Mart',
        'Contact: Mohan',
        'GSTIN: 29BBBBB1111B1Z5',
        'Phone: 9988776655',
        'Address: Indiranagar, Bengaluru',
        'Place of Supply: ${_meta(view, InvoiceFieldKind.placeOfSupply)}',
      ]);
    });

    test('B2B name switches hide those lines', () {
      final hidden = _view('igst_b2b_names_hidden');
      expect(hidden.buyer!.lines.first, 'Mohan Enterprises Pvt Ltd');
      expect(hidden.buyer!.lines.any((l) => l.startsWith('Trade')), isFalse);
      expect(hidden.buyer!.lines.any((l) => l.startsWith('GSTIN')), isFalse);
      expect(hidden.buyer!.lines.any((l) => l.startsWith('Place')), isFalse);
    });
  });

  group('non-GST', () {
    final view = _view('non_gst_default');

    test('is a plain bill with subtotal - discount = total', () {
      expect(view.document.title, 'BILL');
      expect(view.document.type, DocumentType.invoice);
      expect(_labels(view), [
        'Subtotal',
        'Discount (₹20.00 off)',
        'Round off',
        'Grand total',
      ]);
      expect(view.hsnSummary, isNull);
      expect(view.meta.any((f) => f.kind == InvoiceFieldKind.taxMode), isFalse);
      expect([
        for (final c in view.columns) c.kind,
      ], isNot(contains(InvoiceColumnKind.gstPercent)));
      expect(view.rows.first[2], '2.50 kg');
      expect(view.seller!.lines, ['Storely']);
      expect(view.buyer!.lines, ['Walk-in Customer']);
    });

    test('composition shop prints a bill of supply with the legend', () {
      final c = _view('composition');
      expect(c.document.type, DocumentType.billOfSupply);
      expect(c.document.title, 'BILL OF SUPPLY');
      expect(c.document.legend, GstScheme.compositionLegend);
      expect(_view('custom_title').document.title, 'ESTIMATE');
    });
  });

  group('credit note', () {
    final view = _view('credit_adjusted');

    test('prints positive figures and references the invoice', () {
      expect(view.document.type, DocumentType.creditNote);
      expect(view.document.title, 'CREDIT NOTE');
      expect(view.document.showsBalance, isFalse);
      expect(view.meta.first.label, 'Credit Note No');
      expect(_meta(view, InvoiceFieldKind.againstInvoice), 'INV/2627/0042');
      expect(view.totals.last.amount, 210);
      expect(view.rows.first[3], '2 ltr');
      expect(view.mrpSavingText, isNull);
    });

    test('settlement says how the amount was returned', () {
      expect(view.payment.lines.map((l) => '${l.label}: ${l.value}'), [
        'Adjusted: ${rupees(210)} against INV/2627/0042',
        'Reason: Damaged pack',
      ]);
      final refund = _view('credit_refund');
      expect(refund.payment.lines.first.value, '${rupees(210)} (Cash)');
      expect(refund.payment.upi, isNull);
      expect(refund.receipt.paymentLines.single.label, 'Refunded');
      expect(refund.receipt.paymentLines.single.amount, 210);
    });
  });

  test('void bill carries the reason and no balance', () {
    final view = _view('void');
    expect(view.voidLabel, 'VOID · Wrong items');
    expect(view.payment.lines, isEmpty);
    expect(view.payment.upi, isNull);
    expect(view.receipt.voidReason, 'Wrong items');
  });

  test('hidden columns and sections stay out of the view', () {
    final view = _view('gst_intra_hidden');
    expect(view.showHeader, isFalse);
    expect(
      [for (final c in view.columns) c.kind],
      [
        InvoiceColumnKind.item,
        InvoiceColumnKind.quantity,
        InvoiceColumnKind.mrp,
        InvoiceColumnKind.rate,
        InvoiceColumnKind.amount,
      ],
    );
    expect(_labels(view), ['CGST', 'SGST', 'Grand total']);
    expect(view.amountInWords, isNull);
    expect(view.hsnSummary, isNull);
    expect(view.payment.isEmpty, isTrue);
    expect(view.footerText, isNull);
    expect(view.meta.map((f) => f.kind), [
      InvoiceFieldKind.number,
      InvoiceFieldKind.date,
      InvoiceFieldKind.taxMode,
    ]);
    expect(view.seller!.lines.first, 'MG Road, Pune');
  });

  test('local bill number prints as Bill #id', () {
    final view = _view('local_number');
    expect(view.number, 'Bill #17');
    expect(view.rawNumber, startsWith('SHOP-LOCAL-'));
  });

  test('receipt facts follow the bill totals', () {
    final r = _view('gst_intra_full', paper: InvoicePaper.mm80).receipt;
    expect(r.hasGst, isTrue);
    expect(r.title, 'TAX INVOICE');
    expect(r.taxLines.map((l) => l.label), ['Taxable', 'CGST', 'SGST']);
    expect(r.discount!.percent, 5);
    expect(r.lines.first.discount, 52.5);
    expect(r.paymentLines.map((l) => l.label), ['Paid', 'Balance due']);
    expect(r.upi!.amount, 697);
    expect(r.itemCount, 3);
    expect(r.shopLines, [
      'MG Road, Pune',
      'Ph: 9876543210',
      'GSTIN: 27AAAAA0000A1Z5',
    ]);
  });

  test('style carries the chosen templates and theme colour', () {
    final view = InvoiceView.build(
      bill: _case('non_gst').bill,
      shop: null,
      settings: BillSettings(
        invoiceTemplate: 'modern',
        thermalTemplate: 'compact',
        themeColor: '1f4e79',
      ),
    );
    expect(view.style.pageTemplateId, 'modern');
    expect(view.style.thermalTemplateId, 'compact');
    expect(view.style.accentColor, 0x1F4E79);
    expect(view.paper, InvoicePaper.a4);
  });

  test('sample invoice adds up', () {
    final bill = SampleInvoice.bill();
    final lines = bill.items.fold<double>(0, (s, i) => s + i.lineAmount);
    final taxable = bill.items.fold<double>(
      0,
      (s, i) => s + i.totalTaxableValue,
    );
    final subtotal = bill.items.fold<double>(0, (s, i) => s + i.subtotal);
    expect(subtotal, closeTo(bill.subtotalAmount, 0.001));
    expect(taxable, closeTo(bill.taxableAmount, 0.001));
    expect(lines + bill.roundOffAmount, closeTo(bill.totalAmount, 0.001));
    expect(
      bill.subtotalAmount - bill.discountAmount + bill.roundOffAmount,
      closeTo(bill.totalAmount, 0.001),
    );
    expect(bill.balanceDue, closeTo(102, 0.001));
    final view = InvoiceView.build(bill: bill, shop: SampleInvoice.shop());
    expect(_meta(view, InvoiceFieldKind.supplyType), 'Intra-state');
    expect(view.buyer!.lines.first, 'Sharma Enterprises Pvt Ltd');
  });

  test('sample shop keeps the real shop name', () {
    final shop = SampleInvoice.shopFrom(ShopProfile(name: 'Gupta Store'));
    expect(shop.name, 'Gupta Store');
    expect(shop.gstin, SampleInvoice.shop().gstin);
    expect(SampleInvoice.shopFrom(null).name, 'Acme Traders');
  });

  test('a credit note stored positive is printed as is', () {
    final bill = Bill(
      documentType: Bill.documentCreditNote,
      billNumber: 'CN-1',
      totalAmount: 50,
      itemCount: 1,
      items: [BillItem(productName: 'Soap', sellingPriceSnapshot: 50)],
    );
    final view = InvoiceView.build(bill: bill, shop: null);
    expect(view.totals.last.amount, 50);
    expect(view.document.againstNumber, isNull);
  });
}
