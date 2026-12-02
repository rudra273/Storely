import 'dart:convert';

import 'package:image/image.dart' as img;
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/shop_profile.dart';

/// Fixed bills, shops and settings used to prove invoice output stays the
/// same across refactors (see invoice_output_baseline_test.dart).
class InvoiceBaselineCase {
  final String name;
  final Bill bill;
  final ShopProfile? shop;
  final BillSettings settings;

  const InvoiceBaselineCase(this.name, this.bill, this.shop, this.settings);
}

final _at = DateTime(2026, 11, 14, 15, 42);

String _png(int r, int g, int b) {
  final image = img.Image(width: 6, height: 4);
  img.fill(image, color: img.ColorRgb8(r, g, b));
  return base64Encode(img.encodePng(image));
}

final _regularShop = ShopProfile(
  name: 'Sharma Kirana Store',
  address: 'MG Road, Pune',
  phone: '9876543210',
  email: 'sharma@example.com',
  gstin: '27AAAAA0000A1Z5',
  gstScheme: GstScheme.regular,
  createdAt: _at,
);

final _unregisteredShop = ShopProfile(
  name: 'Ravi General',
  address: 'Station Road',
  phone: '9000000000',
  createdAt: _at,
);

final _compositionShop = ShopProfile(
  name: 'Gupta Traders',
  gstin: '09CCCCC0000C1Z5',
  gstScheme: GstScheme.composition,
  createdAt: _at,
);

BillItem _item(
  String name, {
  required double price,
  double taxable = 0,
  double gst = 0,
  double? gstPercent,
  double cgst = 0,
  double sgst = 0,
  double igst = 0,
  double cess = 0,
  double qty = 1,
  String? unit,
  String? hsn,
  double? mrp,
  String discountMode = Bill.discountModePercent,
  double discountValue = 0,
  double discountAmount = 0,
}) => BillItem(
  productName: name,
  sellingPriceSnapshot: price,
  taxableValueSnapshot: taxable == 0 && gst == 0 ? price : taxable,
  gstSnapshot: gst,
  gstPercentSnapshot: gstPercent,
  cgstAmountSnapshot: cgst,
  sgstAmountSnapshot: sgst,
  igstAmountSnapshot: igst,
  cessAmountSnapshot: cess,
  quantity: qty,
  unit: unit,
  hsnCodeSnapshot: hsn,
  mrpSnapshot: mrp,
  discountMode: discountMode,
  discountValue: discountValue,
  discountAmount: discountAmount,
  createdAt: _at,
);

Bill _gstIntraBill({String number = 'INV/2627/0042'}) => Bill(
  billNumber: number,
  customerName: 'Asha Patil',
  customerPhone: '9123456780',
  customerAddressSnapshot: 'Kothrud, Pune',
  subtotalAmount: 1260,
  discountPercent: 5,
  discountMode: Bill.discountModePercent,
  discountValue: 5,
  discountAmount: 63,
  taxableAmount: 1104.5,
  cgstAmount: 46.25,
  sgstAmount: 46.25,
  roundOffAmount: 0.0,
  totalAmount: 1197,
  itemCount: 3,
  isPaid: false,
  paidAmount: 500,
  paymentMethod: 'upi',
  notes: 'Deliver after 5 pm',
  createdAt: _at,
  items: [
    _item(
      'Basmati Rice 5kg',
      price: 525,
      taxable: 475,
      gst: 23.75,
      gstPercent: 5,
      cgst: 11.875,
      sgst: 11.875,
      qty: 1,
      unit: 'bag',
      hsn: '1006',
      mrp: 560,
      discountMode: Bill.discountModePercent,
      discountValue: 10,
      discountAmount: 52.5,
    ),
    _item(
      'Sunflower Oil 1L',
      price: 210,
      taxable: 189.5,
      gst: 9.5,
      gstPercent: 5,
      cgst: 4.75,
      sgst: 4.75,
      qty: 2,
      unit: 'ltr',
      hsn: '1512',
    ),
    _item(
      'Detergent 2kg',
      price: 315,
      taxable: 250.5,
      gst: 45,
      gstPercent: 18,
      cgst: 22.5,
      sgst: 22.5,
      qty: 1,
      hsn: '3402',
      discountMode: Bill.discountModeAmount,
      discountValue: 10,
      discountAmount: 10,
    ),
  ],
);

Bill _igstB2bBill() => Bill(
  billNumber: 'INV/2627/0043',
  billType: Bill.typeB2b,
  customerName: 'Mohan',
  customerPhone: '9988776655',
  customerGstin: '29BBBBB1111B1Z5',
  customerGstLegalName: 'Mohan Enterprises Pvt Ltd',
  customerGstTradeName: 'Mohan Mart',
  customerAddressSnapshot: 'Indiranagar, Bengaluru',
  placeOfSupplyStateCode: '29',
  taxMode: Bill.taxModeExclusive,
  subtotalAmount: 2000,
  discountMode: Bill.discountModeAmount,
  discountValue: 100,
  discountAmount: 100,
  taxableAmount: 1900,
  igstAmount: 342,
  cessAmount: 19,
  roundOffAmount: -0.4,
  totalAmount: 2260.6,
  itemCount: 2,
  isPaid: false,
  paidAmount: 0,
  createdAt: _at,
  items: [
    _item(
      'Steel Almirah',
      price: 1500,
      taxable: 1425,
      gst: 256.5,
      gstPercent: 18,
      igst: 256.5,
      cess: 14.25,
      hsn: '9403',
    ),
    _item(
      'Paint 1L',
      price: 250,
      taxable: 237.5,
      gst: 42.75,
      gstPercent: 18,
      igst: 42.75,
      cess: 2.375,
      qty: 2,
      unit: 'tin',
      hsn: '3208',
    ),
  ],
);

Bill _nonGstBill() => Bill(
  billNumber: 'BILL-0007',
  customerName: 'Walk-in Customer',
  subtotalAmount: 437.25,
  discountMode: Bill.discountModeAmount,
  discountValue: 20,
  discountAmount: 20,
  roundOffAmount: -0.25,
  totalAmount: 417,
  itemCount: 2,
  isPaid: false,
  paidAmount: 0,
  createdAt: _at,
  items: [
    _item('Sugar', price: 45, qty: 2.5, unit: 'kg'),
    _item('Tea Powder 250g', price: 150, qty: 2),
    _item('Matchbox', price: 2.25, qty: 1),
  ],
);

Bill _creditNote({required bool adjusted}) => Bill(
  billNumber: adjusted ? 'CN/2627/0001' : 'CN/2627/0002',
  documentType: Bill.documentCreditNote,
  originalBillNumber: 'INV/2627/0042',
  customerName: 'Asha Patil',
  subtotalAmount: -210,
  taxableAmount: -200,
  cgstAmount: -5,
  sgstAmount: -5,
  totalAmount: -210,
  itemCount: 1,
  paidAmount: -210,
  paymentMethod: adjusted ? 'credit_note' : 'cash',
  cancelReason: 'Damaged pack',
  createdAt: _at,
  items: [
    _item(
      'Sunflower Oil 1L',
      price: 105,
      taxable: 100,
      gst: 5,
      gstPercent: 5,
      cgst: 2.5,
      sgst: 2.5,
      qty: -2,
      unit: 'ltr',
      hsn: '1512',
    ),
  ],
);

Bill _voidBill() => Bill(
  billNumber: 'INV/2627/0044',
  customerName: 'Kiran',
  subtotalAmount: 300,
  totalAmount: 300,
  itemCount: 1,
  isPaid: false,
  paidAmount: 0,
  lifecycleStatus: Bill.lifecycleCancelled,
  cancelReason: 'Wrong items',
  createdAt: _at,
  items: [_item('Notebook', price: 60, qty: 5)],
);

Bill _hindiBill() => Bill(
  billNumber: 'INV/2627/0045',
  customerName: 'रमेश कुमार',
  subtotalAmount: 120,
  totalAmount: 120,
  itemCount: 1,
  paymentMethod: 'cash',
  notes: 'धन्यवाद',
  createdAt: _at,
  items: [_item('आटा 1kg', price: 60, qty: 2)],
);

Bill _localBill() => Bill(
  id: 17,
  billNumber: 'SHOP-LOCAL-local-20261114-0001',
  subtotalAmount: 99,
  totalAmount: 99,
  itemCount: 1,
  paymentMethod: 'card',
  createdAt: _at,
  items: [_item('Pen', price: 9.9, qty: 10)],
);

final _fullSettings = BillSettings(
  upiId: 'sharma@okaxis',
  bankDetails: 'Sharma Kirana Store\nA/c 001122334455\nIFSC HDFC0000123',
  termsText: 'Goods once sold will not be taken back.',
  shopLogoBase64: _png(245, 166, 35),
  showDigitalSignature: true,
  digitalSignatureBase64: _png(20, 30, 60),
);

final _hiddenSettings = BillSettings(
  showInvoiceTitle: false,
  showShopName: false,
  showShopEmail: false,
  showCustomerPhone: false,
  showInvoiceSupplyType: false,
  showInvoicePlaceOfSupply: false,
  showItemSerialColumn: false,
  showHsnColumn: false,
  showGstPercentColumn: false,
  showGstAmountColumn: false,
  showTaxableAmount: false,
  showGstTotal: false,
  showAmountInWords: false,
  showHsnSummary: false,
  showPaymentDetails: false,
  showFooterText: false,
  showDiscount: false,
  showUpiQr: false,
);

List<InvoiceBaselineCase> invoiceBaselineCases() => [
  InvoiceBaselineCase(
    'gst_intra_full',
    _gstIntraBill(),
    _regularShop,
    _fullSettings,
  ),
  InvoiceBaselineCase(
    'gst_intra_default',
    _gstIntraBill(),
    _regularShop,
    BillSettings(),
  ),
  InvoiceBaselineCase(
    'gst_intra_hidden',
    _gstIntraBill(),
    _regularShop,
    _hiddenSettings,
  ),
  InvoiceBaselineCase(
    'gst_no_breakdown',
    _gstIntraBill(),
    _regularShop,
    BillSettings(showGstBreakdown: false, showCgstSgstIgst: false),
  ),
  InvoiceBaselineCase('igst_b2b', _igstB2bBill(), _regularShop, _fullSettings),
  InvoiceBaselineCase(
    'igst_b2b_names_hidden',
    _igstB2bBill(),
    _regularShop,
    BillSettings(
      showCustomerLegalName: false,
      showCustomerTradeName: false,
      showCustomerPlaceOfSupply: false,
      showCustomerGstin: false,
    ),
  ),
  InvoiceBaselineCase(
    'non_gst',
    _nonGstBill(),
    _unregisteredShop,
    _fullSettings,
  ),
  InvoiceBaselineCase('non_gst_default', _nonGstBill(), null, BillSettings()),
  InvoiceBaselineCase(
    'composition',
    _nonGstBill(),
    _compositionShop,
    BillSettings(),
  ),
  InvoiceBaselineCase(
    'custom_title',
    _nonGstBill(),
    _compositionShop,
    BillSettings(invoiceTitle: 'Estimate', footerText: 'Visit again'),
  ),
  InvoiceBaselineCase(
    'credit_adjusted',
    _creditNote(adjusted: true),
    _regularShop,
    _fullSettings,
  ),
  InvoiceBaselineCase(
    'credit_refund',
    _creditNote(adjusted: false),
    _regularShop,
    BillSettings(),
  ),
  InvoiceBaselineCase('void', _voidBill(), _unregisteredShop, _fullSettings),
  InvoiceBaselineCase(
    'hindi',
    _hindiBill(),
    ShopProfile(name: 'शर्मा किराना', createdAt: _at),
    BillSettings(),
  ),
  InvoiceBaselineCase('local_number', _localBill(), null, _fullSettings),
];
