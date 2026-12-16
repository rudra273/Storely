import '../models/bill.dart';
import '../models/shop_profile.dart';

/// A realistic sample bill for the invoice preview in Bill Settings: a B2B
/// intra-state GST sale of three hardware lines with a 10% bill discount,
/// round off and a part payment, so every switch has something to show.
class SampleInvoice {
  const SampleInvoice._();

  static final _date = DateTime(2026, 6, 5, 11, 30);

  static ShopProfile shop() => ShopProfile(
    name: 'Acme Traders',
    address: '14 Market Road, Pune 411001',
    phone: '+91 98765 43210',
    email: 'sales@acme.in',
    gstin: '27AAAAA0000A1Z5',
    gstScheme: GstScheme.regular,
    createdAt: _date,
  );

  /// [shop] with the sample's details filling anything the real shop lacks,
  /// so the preview shows the shop's own name and GSTIN when it has them.
  static ShopProfile shopFrom(ShopProfile? real) {
    final sample = shop();
    String? pick(String? value, String? fallback) =>
        (value ?? '').trim().isEmpty ? fallback : value;
    if (real == null || real.name.trim().isEmpty) return sample;
    return ShopProfile(
      name: real.name,
      address: pick(real.address, sample.address),
      city: real.city,
      stateCode: real.stateCode,
      pincode: real.pincode,
      pan: real.pan,
      phone: pick(real.phone, sample.phone),
      email: pick(real.email, sample.email),
      gstin: pick(real.gstin, sample.gstin),
      gstScheme: (real.gstin ?? '').trim().isEmpty
          ? sample.gstScheme
          : real.gstScheme,
      createdAt: _date,
    );
  }

  /// [number] replaces the sample invoice number, e.g. the shop's next one.
  static Bill bill({String? number}) {
    // Each line: selling price incl. 18% GST; after the 10% bill discount
    // the taxable value per unit is 90% of the pre-tax price.
    BillItem line(String name, double price, double taxable, double qty) {
      final gst = taxable * 0.18;
      return BillItem(
        productName: name,
        hsnCodeSnapshot: '7318',
        unit: 'pcs',
        quantity: qty,
        sellingPriceSnapshot: price,
        taxableValueSnapshot: taxable,
        gstSnapshot: gst,
        gstPercentSnapshot: 18,
        cgstAmountSnapshot: gst / 2,
        sgstAmountSnapshot: gst / 2,
        createdAt: _date,
      );
    }

    return Bill(
      billNumber: (number ?? '').trim().isEmpty ? 'INV/26-27/0042' : number!,
      billType: Bill.typeB2b,
      customerName: 'Rahul Sharma',
      customerPhone: '+91 91234 56789',
      customerGstin: '27BBBBB1111B2Z6',
      customerGstLegalName: 'Sharma Enterprises Pvt Ltd',
      customerGstTradeName: 'Sharma Stores',
      customerAddressSnapshot: '5 Hill View, Pune',
      placeOfSupplyStateCode: '27',
      subtotalAmount: 224.20,
      discountPercent: 10,
      discountValue: 10,
      discountAmount: 22.42,
      taxableAmount: 171,
      cgstAmount: 15.39,
      sgstAmount: 15.39,
      roundOffAmount: 0.22,
      totalAmount: 202,
      itemCount: 3,
      isPaid: false,
      paidAmount: 100,
      paymentMethod: 'upi',
      createdAt: _date,
      items: [
        line('Steel Bolt M6', 5.90, 4.50, 20),
        line('Hex Nut M6', 2.36, 1.80, 20),
        line('Washer 6mm', 1.18, 0.90, 50),
      ],
    );
  }
}
