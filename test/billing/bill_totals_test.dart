import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_totals.dart';
import 'package:storely/models/pricing.dart';
import 'package:storely/models/product.dart';

BillItem _item(double price, num qty, {double gst = 18}) => BillItem(
  productName: 'Item',
  sellingPriceSnapshot: price,
  gstPercentSnapshot: gst,
  quantity: qty,
);

BillTotals _totals(
  List<BillItem> items, {
  double discount = 0,
  bool registered = true,
  bool interState = false,
  bool roundOff = false,
}) => BillTotals.forCart(
  items,
  discountPercent: discount,
  gstRegistered: registered,
  interState: interState,
  roundOff: roundOff,
);

BillItem _line({
  double price = 100,
  double qty = 1,
  double gst = 0,
  double cess = 0,
  String taxType = TaxType.taxable,
  String? taxMode,
}) => BillItem(
  productName: 'Line',
  sellingPriceSnapshot: price,
  quantity: qty,
  gstPercentSnapshot: gst,
  cessPercentSnapshot: cess,
  taxTypeSnapshot: taxType,
  taxMode: taxMode,
);

void main() {
  group('cess math (ExactDecimal)', () {
    test('exclusive: GST and cess are added on the taxable value', () {
      final result = BillTotals.calculate(
        [_line(price: 100, qty: 2, gst: 28, cess: 12)],
        taxMode: Bill.taxModeExclusive,
        gstRegistered: true,
        interState: false,
        roundOffMode: Bill.roundOffNone,
      );
      final t = result.totals;
      expect(t.taxableAmount, 200);
      expect(t.gstAmount, 56);
      expect(t.cgstAmount, 28);
      expect(t.sgstAmount, 28);
      expect(t.cessAmount, 24);
      expect(t.grandTotal, 280);
      final line = result.items.single;
      expect(line.totalCess, 24);
      expect(line.totalGst, 56);
      expect(line.lineAmount, 280);
      expect(line.cessPercentSnapshot, 12);
    });

    test('inclusive: taxable = net / (1 + (gst + cess) / 100)', () {
      final result = BillTotals.calculate(
        [_line(price: 140, gst: 28, cess: 12)],
        taxMode: Bill.taxModeInclusive,
        gstRegistered: true,
        interState: true,
        roundOffMode: Bill.roundOffNone,
      );
      final t = result.totals;
      expect(t.taxableAmount, 100);
      expect(t.igstAmount, 28);
      expect(t.cessAmount, 12);
      expect(t.grandTotal, 140);
      expect(t.taxableAmount + t.gstAmount + t.cessAmount, 140);
    });

    test('inclusive rounding keeps taxable + GST + cess = line total', () {
      final result = BillTotals.calculate(
        [_line(price: 99.99, qty: 3, gst: 18, cess: 3)],
        gstRegistered: true,
        interState: false,
        roundOffMode: Bill.roundOffNone,
      );
      final t = result.totals;
      // 299.97 / 1.21 = 247.909...
      expect(t.taxableAmount, 247.91);
      expect(t.cessAmount, 7.44);
      expect(t.gstAmount, 44.62);
      expect(t.grandTotal, 299.97);
      final saved = BillTotals.fromTaxedItems(
        result.items,
        roundOff: false,
        roundOffMode: Bill.roundOffNone,
      );
      expect(saved.cessAmount, t.cessAmount);
      expect(saved.grandTotal, t.grandTotal);
    });

    test('inclusive cess-only line puts the rounding remainder into cess', () {
      final result = BillTotals.calculate(
        [_line(price: 10.01, qty: 3, gst: 0, cess: 12)],
        gstRegistered: true,
        interState: false,
        roundOffMode: Bill.roundOffNone,
      );
      final t = result.totals;
      expect(t.gstAmount, 0);
      expect(t.taxableAmount + t.cessAmount, closeTo(30.03, 1e-9));
      final line = result.items.single;
      expect(line.totalGst, 0);
      expect(line.totalTaxableValue + line.totalCess, closeTo(30.03, 1e-9));
    });

    test('unregistered shop never charges cess', () {
      final t = BillTotals.calculate(
        [_line(price: 100, gst: 28, cess: 12)],
        taxMode: Bill.taxModeExclusive,
        gstRegistered: false,
        interState: false,
        roundOffMode: Bill.roundOffNone,
      ).totals;
      expect(t.cessAmount, 0);
      expect(t.grandTotal, 100);
    });
  });

  group('None / Tax Exempt', () {
    for (final type in [TaxType.none, TaxType.exempt]) {
      for (final mode in [Bill.taxModeInclusive, Bill.taxModeExclusive]) {
        test('$type ($mode) carries zero GST and cess', () {
          final result = BillTotals.calculate(
            [_line(price: 250, qty: 2, gst: 18, cess: 12, taxType: type)],
            taxMode: mode,
            gstRegistered: true,
            interState: false,
            roundOffMode: Bill.roundOffNone,
          );
          final t = result.totals;
          expect(t.gstAmount, 0);
          expect(t.cessAmount, 0);
          expect(t.taxableAmount, 500);
          expect(t.grandTotal, 500);
          expect(result.items.single.taxTypeSnapshot, type);
        });
      }
    }

    test('pricing treats exempt items as GST-free', () {
      final breakdown = PricingCalculator.resolveProductPrice(
        Product(
          name: 'Milk',
          sellingPrice: 50,
          gstPercent: 5,
          taxType: TaxType.exempt,
          quantity: 1,
        ),
        GlobalPricingSettings(gstRegistered: true),
      );
      expect(breakdown.gstPercent, 0);
      expect(breakdown.outputGstAmount, 0);
    });
  });

  group('BillTotals GST math', () {
    test('Rs.100 incl. 18% x1: taxable + tax equals the price', () {
      final t = _totals([_item(100, 1)]);
      expect(t.taxableAmount, 84.75);
      expect(t.gstAmount, 15.25);
      expect(t.cgstAmount, 7.63);
      expect(t.sgstAmount, 7.62);
      expect(t.netAmount, 100);
      expect(t.grandTotal, 100);
    });

    test('Rs.100 incl. 18% x100: no per-unit rounding blow-up', () {
      // Old code rounded per unit then multiplied: CGST+SGST = 1526.00 and
      // taxable + tax = 10001.
      final t = _totals([_item(100, 100)]);
      expect(t.taxableAmount, 8474.58);
      expect(t.gstAmount, 1525.42);
      expect(t.cgstAmount + t.sgstAmount, closeTo(1525.42, 1e-9));
      expect(t.grandTotal, 10000);
    });

    test('discount applies before tax', () {
      final t = _totals([_item(100, 3)], discount: 10);
      expect(t.subtotal, 300);
      expect(t.discountAmount, 30);
      expect(t.netAmount, 270);
      expect(t.taxableAmount + t.gstAmount, closeTo(270, 1e-9));
    });

    test('inter-state supply uses IGST only', () {
      final t = _totals([_item(118, 2)], interState: true);
      expect(t.igstAmount, 36);
      expect(t.cgstAmount, 0);
      expect(t.sgstAmount, 0);
      expect(t.taxableAmount, 200);
    });

    test('inter-state fractional returns reverse IGST, not CGST/SGST', () {
      final t = _totals(
        [_item(105, -0.125, gst: 5)],
        discount: 12.5,
        interState: true,
        roundOff: true,
      );
      expect(t.taxableAmount, -10.94);
      expect(t.igstAmount, -0.54);
      expect(t.cgstAmount, 0);
      expect(t.sgstAmount, 0);
      expect(t.grandTotal, -11);
    });

    test('unregistered shop charges no GST', () {
      final t = _totals([_item(100, 2)], registered: false);
      expect(t.gstAmount, 0);
      expect(t.taxableAmount, 200);
      expect(t.grandTotal, 200);
    });

    test('round-off to nearest rupee, both directions', () {
      final up = _totals([_item(58.6, 1)], roundOff: true);
      expect(up.roundOffAmount, 0.4);
      expect(up.grandTotal, 59);

      final down = _totals([_item(58.4, 1)], roundOff: true);
      expect(down.roundOffAmount, -0.4);
      expect(down.grandTotal, 58);

      final off = _totals([_item(58.4, 1)]);
      expect(off.roundOffAmount, 0);
      expect(off.grandTotal, 58.4);
    });

    test('random carts always reconcile to the paisa', () {
      final rng = Random(42);
      const rates = [0.0, 5, 18, 40];
      for (var run = 0; run < 500; run++) {
        final items = List.generate(
          1 + rng.nextInt(6),
          (_) => _item(
            (rng.nextInt(500000) + 1) / 100,
            rng.nextBool()
                ? 1 + rng.nextInt(50)
                : (rng.nextInt(5000) + 1) / 1000,
            gst: rates[rng.nextInt(rates.length)].toDouble(),
          ),
        );
        final t = _totals(
          items,
          discount: rng.nextInt(4) * 5.0,
          interState: rng.nextBool(),
          roundOff: rng.nextBool(),
        );
        final taxPlusTaxable =
            t.taxableAmount + t.cgstAmount + t.sgstAmount + t.igstAmount;
        expect(taxPlusTaxable, closeTo(t.netAmount, 1e-6), reason: '$run');
        expect(
          t.subtotal - t.discountAmount,
          closeTo(t.netAmount, 1e-6),
          reason: '$run',
        );
        expect(
          t.netAmount + t.roundOffAmount,
          closeTo(t.grandTotal, 1e-6),
          reason: '$run',
        );
        expect(t.roundOffAmount.abs(), lessThanOrEqualTo(0.5));
      }
    });
  });

  test('roundMoney rounds half-paise up despite float storage', () {
    expect(roundMoney(1.005), 1.01);
    expect(roundMoney(2.675), 2.68);
    expect(roundMoney(-1.005), -1.01);
  });
}
