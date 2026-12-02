import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/shop_profile.dart';

import 'invoice_baseline_samples.dart';

/// Bills for the template matrix: the baseline cases that matter for
/// layout plus a 40-item bill with long names and a GST + cess bill.
final _at = DateTime(2026, 11, 14, 15, 42);

final templateShop = ShopProfile(
  name: 'Sharma Kirana & General Store',
  address: 'Shop 4, MG Road, Camp, Pune 411001',
  phone: '9876543210',
  email: 'sharma@example.com',
  gstin: '27AAAAA0000A1Z5',
  gstScheme: GstScheme.regular,
  createdAt: _at,
);

/// [count] lines at 18% GST, tax-inclusive ₹118 each (taxable ₹100).
Bill manyItemsBill(int count) {
  const names = [
    'Basmati Rice Premium Long Grain Extra Aged 5kg Family Pack',
    'Sunflower Oil 1L',
    'Detergent Powder Lemon Fresh 2kg',
    'Toor Dal Unpolished 1kg',
    'Tea Leaves Assam Strong 500g',
  ];
  final items = <BillItem>[];
  var qtyTotal = 0.0;
  for (var i = 0; i < count; i++) {
    final qty = (i % 3 + 1).toDouble();
    qtyTotal += qty;
    items.add(
      BillItem(
        productName: '${names[i % names.length]} #${i + 1}',
        sellingPriceSnapshot: 118,
        taxableValueSnapshot: 100,
        gstSnapshot: 18,
        gstPercentSnapshot: 18,
        cgstAmountSnapshot: 9,
        sgstAmountSnapshot: 9,
        quantity: qty,
        unit: 'pcs',
        hsnCodeSnapshot: i.isEven ? '1006' : '3402',
        createdAt: _at,
      ),
    );
  }
  return Bill(
    billNumber: 'INV/26-27/0100',
    customerName: 'Asha Patil',
    customerPhone: '9123456780',
    subtotalAmount: 118 * qtyTotal,
    taxableAmount: 100 * qtyTotal,
    cgstAmount: 9 * qtyTotal,
    sgstAmount: 9 * qtyTotal,
    totalAmount: 118 * qtyTotal,
    itemCount: count,
    isPaid: true,
    paidAmount: 118 * qtyTotal,
    paymentMethod: 'cash',
    createdAt: _at,
    items: items,
  );
}

/// One 28% GST + 12% cess line, tax-exclusive: taxable 100 x 2.
Bill cessBill() => Bill(
  billNumber: 'INV/26-27/0101',
  customerName: 'Walk-in',
  taxMode: Bill.taxModeExclusive,
  subtotalAmount: 200,
  taxableAmount: 200,
  cgstAmount: 28,
  sgstAmount: 28,
  cessAmount: 24,
  totalAmount: 280,
  itemCount: 1,
  isPaid: true,
  paidAmount: 280,
  paymentMethod: 'cash',
  createdAt: _at,
  items: [
    BillItem(
      productName: 'Aerated Drink 2L',
      sellingPriceSnapshot: 100,
      taxableValueSnapshot: 100,
      gstSnapshot: 28,
      gstPercentSnapshot: 28,
      cgstAmountSnapshot: 14,
      sgstAmountSnapshot: 14,
      cessPercentSnapshot: 12,
      cessAmountSnapshot: 12,
      taxMode: Bill.taxModeExclusive,
      quantity: 2,
      unit: 'btl',
      hsnCodeSnapshot: '2202',
      createdAt: _at,
    ),
  ],
);

/// The cases every template is checked against, by name.
Map<String, InvoiceBaselineCase> templateCases() {
  final baseline = {for (final c in invoiceBaselineCases()) c.name: c};
  final full = baseline['gst_intra_full']!.settings;
  return {
    'gst_intra': baseline['gst_intra_full']!,
    'igst_b2b': baseline['igst_b2b']!,
    'non_gst': baseline['non_gst']!,
    'credit_note': baseline['credit_adjusted']!,
    'void': baseline['void']!,
    'hindi': baseline['hindi']!,
    'hidden': baseline['gst_intra_hidden']!,
    'composition': baseline['composition']!,
    'items_40': InvoiceBaselineCase(
      'items_40',
      manyItemsBill(40),
      templateShop,
      full,
    ),
    'cess': InvoiceBaselineCase(
      'cess',
      cessBill(),
      templateShop,
      BillSettings(),
    ),
  };
}
