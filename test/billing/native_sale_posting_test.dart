import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_totals.dart';
import 'package:storely/models/native_sale_posting.dart';
import 'package:storely/models/product.dart';

String id(int value) =>
    '00000000-0000-4000-8000-${value.toString().padLeft(12, '0')}';
Map<String, dynamic> capture({
  double quantity = 1,
  double discount = 0,
  double? paid,
}) {
  final created = DateTime(2026, 11, 22, 12, 34, 56, 123);
  final factor = 1 - discount / 100;
  final item = BillItem(
    uuid: id(2),
    shopId: 'shop',
    billUuid: id(1),
    productUuid: id(3),
    productName: 'Tea',
    sellingPriceSnapshot: 118,
    taxableValueSnapshot: 100 * factor,
    gstSnapshot: 18 * factor,
    cgstAmountSnapshot: 9 * factor,
    sgstAmountSnapshot: 9 * factor,
    quantity: quantity,
    createdAt: created,
  );
  final subtotal = item.subtotal;
  final total = item.lineAmount;
  final amountPaid = paid ?? total;
  return {
    'version': 1,
    'device_id': 'device-001',
    'invoice':
        Bill(
            uuid: id(1),
            shopId: 'shop',
            billNumber: 'INV-ORIGINAL',
            customerName: 'Original Customer',
            subtotalAmount: subtotal,
            discountPercent: discount,
            discountAmount: double.parse((subtotal - total).toStringAsFixed(2)),
            taxableAmount: item.totalTaxableValue,
            cgstAmount: item.totalCgst,
            sgstAmount: item.totalSgst,
            totalAmount: total,
            paidAmount: amountPaid,
            balanceDue: total - amountPaid,
            isPaid: amountPaid == total,
            itemCount: 1,
            createdAt: created,
            deviceId: 'device-001',
          ).toMap()
          ..remove('id')
          ..remove('customer_id'),
    'items': [
      item.toMap(1)
        ..remove('id')
        ..remove('bill_id')
        ..remove('product_id'),
    ],
    'payments': amountPaid > 0
        ? [
            {
              'uuid': id(5),
              'shop_id': 'shop',
              'bill_uuid': id(1),
              'amount': amountPaid,
              'payment_method': 'cash',
              'payment_reference': null,
              'received_at': created.toIso8601String(),
              'deleted_at': null,
            },
          ]
        : <dynamic>[],
    'movements': [
      {
        'uuid': id(4),
        'shop_id': 'shop',
        'product_uuid': id(3),
        'quantity_delta': -quantity,
        'movement_type': 'sale',
        'source_type': 'bill',
        'source_document_type': 'bill',
        'source_document_uuid': id(1),
        'deleted_at': null,
      },
    ],
  };
}

void main() {
  group('native sale payload (API M1.0 contract)', () {
    test('service + cess line: no movement_uuid, GST-only tax_amount', () {
      final created = DateTime(2026, 11, 28, 10, 0, 0, 1);
      final taxed = BillTotals.calculate(
        [
          BillItem(
            uuid: id(2),
            shopId: 'shop',
            billUuid: id(1),
            productUuid: id(3),
            productName: 'Hookah service',
            sellingPriceSnapshot: 140,
            gstPercentSnapshot: 28,
            cessPercentSnapshot: 12,
            itemTypeSnapshot: ItemType.service,
            createdAt: created,
          ),
        ],
        gstRegistered: true,
        interState: false,
      );
      final t = taxed.totals;
      final capture = {
        'version': 1,
        'device_id': 'device-001',
        'invoice':
            Bill(
                uuid: id(1),
                shopId: 'shop',
                billNumber: 'INV-1',
                subtotalAmount: t.subtotal,
                taxableAmount: t.taxableAmount,
                cgstAmount: t.cgstAmount,
                sgstAmount: t.sgstAmount,
                cessAmount: t.cessAmount,
                totalAmount: t.grandTotal,
                paidAmount: t.grandTotal,
                balanceDue: 0,
                itemCount: 1,
                createdAt: created,
                deviceId: 'device-001',
              ).toMap()
              ..remove('id')
              ..remove('customer_id'),
        'items': [
          taxed.items.single.toMap(1, billUuid: id(1))
            ..remove('id')
            ..remove('bill_id')
            ..remove('product_id'),
        ],
        'payments': [
          {
            'uuid': id(5),
            'shop_id': 'shop',
            'bill_uuid': id(1),
            'amount': t.grandTotal,
            'payment_method': 'cash',
            'payment_reference': null,
            'received_at': created.toIso8601String(),
            'deleted_at': null,
          },
        ],
        'movements': <dynamic>[],
      };
      final body = nativeSaleRequest(jsonEncode(capture))!;
      final line = (body['lines'] as List).single as Map;
      expect(line.containsKey('movement_uuid'), isFalse);
      expect(line['taxable_amount'], '100.00');
      expect(line['tax_amount'], '28.00');
      expect(line['cess_amount'], '12.00');
      expect(line['total_amount'], '140.00');
      expect(body['cess_amount'], '12.00');
    });
  });

  test(
    'maps original IDs, date, line tax snapshots and exact money strings',
    () {
      final raw = capture();
      final body = nativeSaleRequest(jsonEncode(raw))!;
      expect(body['invoice_uuid'], id(1));
      expect(body['invoice_number'], 'INV-ORIGINAL');
      expect(body['created_at'], '2026-11-22T12:34:56.123');
      expect(body['device_id'], 'device-001');
      expect(body['total_amount'], '118.00');
      expect(body['paid_amount'], '118.00');
      expect(body['balance_due'], '0.00');
      expect(body['settlement_choice'], 'full');
      expect(body['allow_unassigned_credit'], isFalse);
      expect(body['payment_uuid'], id(5));
      expect(body['payment'], {
        'amount': '118.00',
        'method': 'cash',
        'reference': null,
      });
      expect(body['lines'], [
        {
          'line_uuid': id(2),
          'movement_uuid': id(4),
          'product_uuid': id(3),
          'name': 'Tea',
          'quantity': '1',
          'subtotal': '118.00',
          'taxable_amount': '100.00',
          'tax_amount': '18.00',
          'discount_mode': 'percent',
          'discount_value': '0',
          'discount_amount': '0.00',
          'total_amount': '118.00',
          'snapshot': {
            'hsn_code_snapshot': null,
            'hsn_type_snapshot': null,
            'unit_name': null,
            'purchase_price_snapshot': '0.000000000',
            'cost_snapshot': '0.000000000',
            'profit_snapshot': '0.000000000',
          },
        },
      ]);
      expect(body['cart']['items'], [
        {'product_uuid': id(3), 'quantity': '1'},
      ]);
      expect(jsonEncode(raw), jsonEncode(capture()));
    },
  );
  test(
    'fractional and discounted lines use saved taxed values, never current prices',
    () {
      final fractional = nativeSaleRequest(
        jsonEncode(capture(quantity: 0.125)),
      )!;
      expect(fractional['lines'].single['taxable_amount'], '12.50');
      expect(fractional['lines'].single['tax_amount'], '2.25');
      expect(fractional['total_amount'], '14.75');
      final discounted = nativeSaleRequest(jsonEncode(capture(discount: 10)))!;
      expect(discounted['subtotal'], '118.00');
      expect(discounted['discount_amount'], '11.80');
      expect(discounted['total_amount'], '106.20');
      expect(discounted['cart']['discount_percent'], '10');
    },
  );
  test(
    'partial/unpaid requires saved customer identity and recognized phone',
    () {
      for (final paid in [0.0, 50.0]) {
        final raw = capture(paid: paid);
        expect(nativeSaleRequest(jsonEncode(raw)), isNull);
        raw['invoice']['customer_uuid'] = id(7);
        raw['invoice']['customer_phone'] = '9876543210';
        final body = nativeSaleRequest(jsonEncode(raw))!;
        expect(body['settlement_choice'], paid == 0 ? 'unpaid' : 'partial');
        expect(body['payment_uuid'], paid == 0 ? null : id(5));
        expect(body['allow_unassigned_credit'], isFalse);
      }
    },
  );
  test('noncash reference is preserved and exact retry body is stable', () {
    final raw = capture();
    raw['invoice']['payment_method'] = 'upi';
    raw['payments'].single['payment_method'] = 'upi';
    raw['payments'].single['payment_reference'] = 'ORIGINAL-REF';
    final text = jsonEncode(raw);
    expect(nativeSaleRequest(text)!['payment']['reference'], 'ORIGINAL-REF');
    expect(
      jsonEncode(nativeSaleRequest(text)),
      jsonEncode(nativeSaleRequest(text)),
    );
  });
  test(
    'historical nullable text stays exact, with no snapshot cleaner rewriting',
    () {
      final raw = capture();
      final line = raw['items'].single;
      line['hsn_code_snapshot'] = ' 09-X ';
      line['hsn_type_snapshot'] = 'legacy sac';
      line['unit_name'] = '箱  pcs ';
      final proof = nativeSaleRequest(
        jsonEncode(raw),
      )!['lines'].single['snapshot'];
      expect(proof['hsn_code_snapshot'], ' 09-X ');
      expect(proof['hsn_type_snapshot'], 'legacy sac');
      expect(proof['unit_name'], '箱  pcs ');
      expect(line['hsn_code_snapshot'], ' 09-X ');
    },
  );
  test(
    'cost proof normalizes nearby SQLite noise without changing line money or terms',
    () {
      final raw = capture();
      final original = nativeSaleRequest(jsonEncode(raw))!;
      final line = raw['items'].single;
      line['purchase_price_snapshot'] = 100.00000000000001;
      line['cost_snapshot'] = 99.99999999999999;
      line['profit_snapshot'] = -0.0000000004;
      final updated = nativeSaleRequest(jsonEncode(raw))!;
      final termsBefore = Map<String, dynamic>.from(original['lines'].single)
        ..remove('snapshot');
      final termsAfter = Map<String, dynamic>.from(updated['lines'].single)
        ..remove('snapshot');
      expect(termsAfter, termsBefore);
      expect(updated['cart'], original['cart']);
      expect(updated['total_amount'], original['total_amount']);
      expect(updated['lines'].single['snapshot'], {
        'hsn_code_snapshot': null,
        'hsn_type_snapshot': null,
        'unit_name': null,
        'purchase_price_snapshot': '100.000000000',
        'cost_snapshot': '100.000000000',
        'profit_snapshot': '0.000000000',
      });
    },
  );
  test('the bill note is uploaded, and left out when there is none', () {
    final raw = capture();
    expect(nativeSaleRequest(jsonEncode(raw))!.containsKey('notes'), isFalse);
    (raw['invoice'] as Map)['notes'] = 'Deliver after 6 pm';
    expect(nativeSaleRequest(jsonEncode(raw))!['notes'], 'Deliver after 6 pm');
    (raw['invoice'] as Map)['notes'] = '😀' * 500;
    expect(nativeSaleRequest(jsonEncode(raw))!['notes'], '😀' * 500);
    (raw['invoice'] as Map)['notes'] = 'x' * 501;
    expect(nativeSaleRequest(jsonEncode(raw)), isNull);
  });

  test('historical text length counts Unicode scalars without rewriting', () {
    final raw = capture();
    raw['items'].single['unit_name'] = '箱' * 30;
    final body = nativeSaleRequest(jsonEncode(raw))!;
    expect(body['lines'].single['snapshot']['unit_name'], '箱' * 30);
  });
  test('nonfinite decoded numeric proof fails closed', () {
    for (final field in [
      'purchase_price_snapshot',
      'cost_snapshot',
      'profit_snapshot',
    ]) {
      final raw = jsonEncode(capture());
      final malformed = raw.replaceFirst(
        RegExp('"$field":0(?:\\.0)?'),
        '"$field":1e999',
      );
      expect(malformed, isNot(raw));
      expect(nativeSaleRequest(malformed), isNull);
    }
  });
  final proofNumbers = <num, String>{
    1.2345678904: '1.234567890',
    1.2345678905: '1.234567891',
    -1.2345678904: '-1.234567890',
    -1.2345678905: '-1.234567891',
    0.0000000005: '0.000000001',
    -0.0000000005: '-0.000000001',
    -0.0: '0.000000000',
    10000000.1: '10000000.100000000',
    -10000000.1: '-10000000.100000000',
    999999999: '999999999.000000000',
    -999999999: '-999999999.000000000',
  };
  for (final entry in proofNumbers.entries) {
    test('signed profit proof rounds ${entry.key} half up to nine places', () {
      final raw = capture();
      raw['items'].single['profit_snapshot'] = entry.key;
      expect(
        nativeSaleRequest(
          jsonEncode(raw),
        )!['lines'].single['snapshot']['profit_snapshot'],
        entry.value,
      );
    });
  }
  for (final field in ['hsn_code_snapshot', 'hsn_type_snapshot', 'unit_name']) {
    for (final invalid in ['', 123, 'x' * (field == 'unit_name' ? 31 : 21)]) {
      test('invalid exact historical $field=$invalid remains unsupported', () {
        final raw = capture();
        raw['items'].single[field] = invalid;
        expect(nativeSaleRequest(jsonEncode(raw)), isNull);
      });
    }
    test('missing required nullable historical $field is unsupported', () {
      final raw = capture();
      raw['items'].single.remove(field);
      expect(nativeSaleRequest(jsonEncode(raw)), isNull);
    });
  }
  for (final field in [
    'purchase_price_snapshot',
    'cost_snapshot',
    'profit_snapshot',
  ]) {
    for (final invalid in [null, '100.0', 1000000000, -1000000000]) {
      test(
        'historical $field rejects unavailable or out-of-range $invalid',
        () {
          final raw = capture();
          raw['items'].single[field] = invalid;
          expect(nativeSaleRequest(jsonEncode(raw)), isNull);
        },
      );
    }
  }
  for (final field in ['purchase_price_snapshot', 'cost_snapshot']) {
    test('historical $field cannot be negative even if it rounds to zero', () {
      final raw = capture();
      raw['items'].single[field] = -0.0000000001;
      expect(nativeSaleRequest(jsonEncode(raw)), isNull);
    });
  }
  final unsupported = <String, void Function(Map<String, dynamic>)>{
    'future version': (r) => r['version'] = 2,
    'custom line': (r) => r['items'].single['product_uuid'] = null,
    'missing movement': (r) => r['movements'].clear(),
    'wrong stock quantity': (r) => r['movements'].single['quantity_delta'] = -2,
    'extra movement': (r) =>
        r['movements'].add({...r['movements'].single, 'uuid': id(8)}),
    'foreign movement': (r) => r['movements'].single['shop_id'] = 'foreign',
    'wrong stock source': (r) =>
        r['movements'].single['source_document_uuid'] = id(8),
    'deleted payment': (r) => r['payments'].single['deleted_at'] = '2026-11-23',
    'different payment': (r) => r['payments'].single['amount'] = 100,
    'wrong payment method': (r) =>
        r['payments'].single['payment_method'] = 'card',
    'multiple payments': (r) =>
        r['payments'].add({...r['payments'].single, 'uuid': id(8)}),
    'reused identity': (r) => r['payments'].single['uuid'] = id(2),
    'return': (r) => r['invoice']['document_type'] = 'credit_note',
    'cancelled': (r) => r['invoice']['cancelled_at'] = '2026-11-23',
    'duplicate lineage': (r) =>
        r['invoice']['duplicated_from_bill_uuid'] = id(8),
    'commission': (r) => r['invoice']['profit_commission_percent'] = 5,
    'unit commission': (r) => r['items'].single['commission_snapshot'] = 1,
    'bad money scale': (r) => r['invoice']['total_amount'] = '118.001',
    'bad quantity scale': (r) => r['items'].single['quantity'] = 0.0001,
    'invalid identity': (r) => r['invoice']['uuid'] = 'local-invoice',
    'offset time': (r) => r['invoice']['created_at'] = '2026-11-22T12:34:56Z',
    'changed subtotal': (r) => r['invoice']['subtotal_amount'] = 120,
    'foreign item': (r) => r['items'].single['shop_id'] = 'foreign',
    'cash reference': (r) =>
        r['payments'].single['payment_reference'] = 'stale-UPI',
    'duplicate product': (r) {
      r['items'].add({...r['items'].single, 'uuid': id(8)});
      r['movements'].add({...r['movements'].single, 'uuid': id(9)});
    },
  };
  for (final entry in unsupported.entries) {
    test('leaves unsupported ${entry.key} for review', () {
      final raw = jsonDecode(jsonEncode(capture())) as Map<String, dynamic>;
      entry.value(raw);
      expect(nativeSaleRequest(jsonEncode(raw)), isNull);
    });
  }
  test('malformed capture fails closed without throwing', () {
    for (final text in ['', 'null', '[]', '{}', '{"version":1}', '{bad']) {
      expect(nativeSaleRequest(text), isNull);
    }
  });
}
