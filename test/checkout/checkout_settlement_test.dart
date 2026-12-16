import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/checkout_settlement.dart';

void main() {
  group('checkout_settlement helpers', () {
    test('canonical methods and labels match contract', () {
      expect(checkoutPaymentMethods, ['cash', 'upi', 'card', 'bank', 'online']);
      expect(paymentMethodLabel('cash'), 'Cash');
      expect(paymentMethodLabel('upi'), 'UPI');
      expect(paymentMethodLabel('card'), 'Card');
      expect(paymentMethodLabel('bank'), 'Bank transfer');
      expect(paymentMethodLabel('bank_transfer'), 'Bank transfer');
      expect(paymentMethodLabel('online'), 'Online');
      expect(paymentMethodLabel(''), 'Cash');
      expect(paymentMethodLabel('wallet'), 'wallet');
    });

    test(
      'normalizeCheckoutPaymentMethod normalizes unknown values to cash',
      () {
        for (final method in checkoutPaymentMethods) {
          expect(normalizeCheckoutPaymentMethod(method), method);
        }
        expect(normalizeCheckoutPaymentMethod(null), 'cash');
        expect(normalizeCheckoutPaymentMethod('bank_transfer'), 'bank');
        expect(supplierPaymentMethodCode('bank'), 'bank_transfer');
        expect(supplierPaymentMethodCode('bank_transfer'), 'bank_transfer');
        expect(normalizeCheckoutPaymentMethod(''), 'cash');
        expect(normalizeCheckoutPaymentMethod('cheque'), 'cash');
        expect(normalizeCheckoutPaymentMethod(42), 'cash');
      },
    );

    test('checkoutChangePaise parses valid overpayments in exact paise', () {
      final total = BigInt.from(10049); // ₹100.49
      expect(checkoutChangePaise(cashText: '', totalPaise: total), isNull);
      expect(checkoutChangePaise(cashText: '  ', totalPaise: total), isNull);
      expect(checkoutChangePaise(cashText: '-10', totalPaise: total), isNull);
      expect(checkoutChangePaise(cashText: 'abc', totalPaise: total), isNull);
      expect(checkoutChangePaise(cashText: '150.', totalPaise: total), isNull);
      expect(checkoutChangePaise(cashText: '.50', totalPaise: total), isNull);
      expect(
        checkoutChangePaise(cashText: '150.001', totalPaise: total),
        isNull,
      );
      expect(
        checkoutChangePaise(cashText: '100.49', totalPaise: total),
        isNull,
      );
      expect(checkoutChangePaise(cashText: '90', totalPaise: total), isNull);

      expect(
        checkoutChangePaise(cashText: '150', totalPaise: total),
        BigInt.from(4951),
      );
      expect(
        checkoutChangePaise(cashText: ' 100.50 ', totalPaise: total),
        BigInt.from(1),
      );
      expect(
        checkoutChangePaise(cashText: '500.75', totalPaise: BigInt.from(11800)),
        BigInt.from(38275),
      );
    });
  });

  BigInt paid(
    String? status,
    String text, {
    bool customer = true,
    bool consent = false,
  }) => checkoutPaidPaise(
    settlement: status,
    partialText: text,
    totalPaise: BigInt.from(10000),
    hasCustomer: customer,
    allowUnassignedCredit: consent,
  );
  test(
    'requires explicit settlement',
    () => expect(() => paid(null, ''), throwsFormatException),
  );
  for (final value in [
    '',
    'no',
    '-1',
    '0',
    '100',
    '101',
    '.5',
    '50.000',
    '1e1',
    '+5',
    'NaN',
  ]) {
    test(
      'partial rejects $value without clamping',
      () => expect(() => paid('partial', value), throwsFormatException),
    );
  }
  test('exact partial full and unpaid amounts', () {
    expect(paid('partial', ' 50.01 '), BigInt.from(5001));
    expect(paid('paid', ''), BigInt.from(10000));
    expect(paid('unpaid', ''), BigInt.zero);
  });
  test('unassigned credit needs explicit consent', () {
    expect(() => paid('partial', '50', customer: false), throwsFormatException);
    expect(() => paid('unpaid', '', customer: false), throwsFormatException);
    expect(paid('unpaid', '', customer: false, consent: true), BigInt.zero);
    expect(paid('paid', '', customer: false), BigInt.from(10000));
  });
}
