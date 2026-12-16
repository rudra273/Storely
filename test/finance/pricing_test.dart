import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/pricing.dart';
import 'package:storely/models/product.dart';

void main() {
  const registered = GlobalPricingSettings(gstRegistered: true);
  const unregistered = GlobalPricingSettings();

  PriceBreakdown price(
    GlobalPricingSettings global, {
    double sellingPrice = 118,
    double purchasePrice = 80,
    double? gstPercent = 18,
    String taxType = TaxType.taxable,
    String? salesTaxMode,
    String? purchaseTaxMode,
  }) => PricingCalculator.resolveProductPrice(
    Product(
      name: 'Soap',
      sellingPrice: sellingPrice,
      purchasePrice: purchasePrice,
      quantity: 1,
      gstPercent: gstPercent,
      taxType: taxType,
      salesTaxMode: salesTaxMode,
      purchaseTaxMode: purchaseTaxMode,
    ),
    global,
  );

  group('PricingCalculator', () {
    test('the selling price is always the item\'s own price', () {
      final breakdown = price(registered, sellingPrice: 250);
      expect(breakdown.sellingPrice, 250);
    });

    test('a registered shop takes GST out of a with-tax price', () {
      final breakdown = price(registered, salesTaxMode: PriceTaxMode.withTax);
      expect(breakdown.preGstSellingPrice, closeTo(100, 1e-9));
      expect(breakdown.outputGstAmount, closeTo(18, 1e-9));
      expect(breakdown.totalCost, 80);
      expect(breakdown.profitAmount, closeTo(20, 1e-9));
    });

    test('a without-tax price is the taxable value', () {
      final breakdown = price(
        registered,
        sellingPrice: 100,
        salesTaxMode: PriceTaxMode.withoutTax,
      );
      expect(breakdown.preGstSellingPrice, 100);
      expect(breakdown.profitAmount, closeTo(20, 1e-9));
      expect(breakdown.outputGstAmount, closeTo(18, 1e-9));
    });

    test('an unregistered shop charges no GST and pays purchase GST', () {
      final breakdown = price(unregistered, sellingPrice: 120);
      expect(breakdown.outputGstAmount, 0);
      expect(breakdown.preGstSellingPrice, 120);
      expect(breakdown.inputTaxAmount, closeTo(14.4, 1e-9));
      expect(breakdown.totalCost, closeTo(94.4, 1e-9));
      expect(breakdown.profitAmount, closeTo(25.6, 1e-9));
    });

    test('a with-tax purchase price is costed before GST', () {
      final breakdown = price(
        registered,
        purchasePrice: 94.4,
        salesTaxMode: PriceTaxMode.withTax,
        purchaseTaxMode: PriceTaxMode.withTax,
      );
      expect(breakdown.totalCost, closeTo(80, 1e-9));
      expect(breakdown.profitAmount, closeTo(20, 1e-9));
    });

    test('items without GST, exempt or with no rate carry 0%', () {
      expect(price(registered, taxType: TaxType.none).gstPercent, 0);
      expect(price(registered, taxType: TaxType.exempt).gstPercent, 0);
      expect(price(registered, gstPercent: null).gstPercent, 0);
      expect(price(registered, taxType: TaxType.none).outputGstAmount, 0);
    });
  });
}
