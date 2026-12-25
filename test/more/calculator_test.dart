import 'package:flutter_test/flutter_test.dart';
import 'package:storely/utils/calculator.dart';

void main() {
  test('works out sums with × and ÷ first', () {
    expect(calculate('2+3×4'), 14);
    expect(calculate('100−20÷4'), 95);
    expect(calculate('−5+8'), 3);
    expect(calculate('7'), 7);
  });

  test('a percent after + or − is of the amount before it', () {
    expect(calculate('200+10%'), closeTo(220, 1e-9));
    expect(calculate('200−10%'), closeTo(180, 1e-9));
    expect(calculate('200×10%'), closeTo(20, 1e-9));
    expect(calculate('50%'), 0.5);
  });

  test('is null while incomplete or dividing by zero', () {
    for (final text in ['', '5+', '−', '5÷0', '8×2÷0']) {
      expect(calculate(text), isNull, reason: text);
    }
  });

  test('typing keeps the sum valid', () {
    String type(String keys) => keys.split('').fold('', calculatorInput);
    expect(type('5+×3'), '5×3');
    expect(type('1.2.3'), '1.23');
    expect(type('+7'), '7');
    expect(type('.5'), '0.5');
    expect(type('007'), '7');
    expect(type('5%%'), '5%');
    expect(type('9+%'), '9+');
  });

  test('GST is added on top or taken out, and always adds up', () {
    expect(gstSplit(100, 18, included: false), (
      base: 100,
      gst: 18,
      total: 118,
    ));
    expect(gstSplit(118, 18, included: true), (base: 100, gst: 18, total: 118));
    final odd = gstSplit(99.99, 5, included: true);
    expect(odd.base + odd.gst, closeTo(99.99, 0.001));
  });
}
