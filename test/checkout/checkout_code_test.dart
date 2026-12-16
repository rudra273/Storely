import 'package:flutter_test/flutter_test.dart';
import 'package:storely/utils/checkout_code.dart';

void main() {
  group('checkoutBarcodeCandidate', () {
    test('accepts valid trimmed product codes up to 64 characters', () {
      expect(checkoutBarcodeCandidate('SKU123'), 'SKU123');
      expect(checkoutBarcodeCandidate('  SKU-101_a.2  '), 'SKU-101_a.2');
      expect(checkoutBarcodeCandidate('A'), 'A');
      expect(checkoutBarcodeCandidate('8901234567890'), '8901234567890');
      expect(checkoutBarcodeCandidate('A' * 64), 'A' * 64);
      expect(
        checkoutBarcodeCandidate('G1234567890123456789012345678901'),
        'G1234567890123456789012345678901',
      );
    });

    test('rejects invalid formats, UUIDs, URLs, JSON and control chars', () {
      expect(checkoutBarcodeCandidate(''), isNull);
      expect(checkoutBarcodeCandidate('   '), isNull);
      expect(checkoutBarcodeCandidate('A' * 65), isNull);
      expect(checkoutBarcodeCandidate('.SKU'), isNull);
      expect(checkoutBarcodeCandidate('-SKU'), isNull);
      expect(checkoutBarcodeCandidate('_SKU'), isNull);
      expect(checkoutBarcodeCandidate('SKU 123'), isNull);
      expect(checkoutBarcodeCandidate('https://storely.app/p/1'), isNull);
      expect(checkoutBarcodeCandidate('{"uuid":"123"}'), isNull);
      expect(checkoutBarcodeCandidate('[1,2,3]'), isNull);
      expect(
        checkoutBarcodeCandidate('0123456789abcdef0123456789abcdef'),
        isNull,
      );
      expect(
        checkoutBarcodeCandidate('123e4567-e89b-12d3-a456-426614174000'),
        isNull,
      );
      expect(
        checkoutBarcodeCandidate('123E4567-E89B-12D3-A456-426614174000'),
        isNull,
      );
      for (final control in [
        'SKU\n1',
        'SKU\r1',
        'SKU\t1',
        'SKU\x001',
        'SKU\x1f1',
        'SKU\x7f1',
        'SKU\x801',
        'SKU\x9f1',
      ]) {
        expect(checkoutBarcodeCandidate(control), isNull);
      }
    });
  });
}
