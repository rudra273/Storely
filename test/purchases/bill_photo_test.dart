import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/purchase_bill.dart';
import 'package:storely/models/purchase_composer_draft.dart';
import 'package:storely/services/ai/bill_photo.dart';
import 'package:storely/services/ai/item_match.dart';
import 'package:storely/services/ai/stocker.dart';

import '../support/ai_contract.dart';
import '../support/fake_stocker.dart';

Json _case(String id) => stockerReply('bill', id);

/// A reading with some fields of the bill or of line [at] changed.
BillPhotoReading _read(
  String id, {
  Json bill = const {},
  Json line = const {},
}) {
  final json = _case(id);
  (json['bill'] = {...json['bill'] as Json}).addAll(bill);
  final lines = [
    for (final l in json['lines'] as List) {...l as Json},
  ];
  lines.first.addAll(line);
  return BillPhotoReading.fromJson({...json, 'lines': lines});
}

Product _item(String name, {String unit = 'pcs', double cost = 0}) => Product(
  id: 1,
  uuid: name,
  name: name,
  unit: unit,
  quantity: 5,
  purchasePrice: cost,
  sellingPrice: 100,
);

PhotoPurchase _fill(
  BillPhotoReading r, {
  List<String?> packs = const [],
  Product Function(int)? item,
}) => purchaseFromPhoto(r.bill!, [
  for (final (i, line) in r.lines.indexed)
    PhotoChoice(
      line: line,
      product: item?.call(i) ?? _item('Item $i'),
      restock: true,
      packSize: packs.elementAtOrNull(i),
    ),
]);

PurchaseBillTotals _totals(PhotoPurchase p) => PurchaseBillTotals.of([
  for (final l in p.lines)
    if (l.quantityAdded > 0)
      (product: l.product, quantity: l.quantityAdded, bill: l.bill),
], p.details);

List<String> _marks(PhotoPurchase p, [int line = 0]) =>
    p.lines[line].bill!.unclear;

void main() {
  test('every contract reply is read, and nothing outside it', () {
    for (final c in aiCases('stocker_bill')) {
      if (c['reply'] == null) continue;
      final json = _case(c['id'] as String);
      expect(messageProblem('stocker_reply', json), isNull);
      expect(BillPhotoReading.fromJson(json).lines, isNotEmpty);
    }
    expect(
      BillPhotoReading.fromJson({
        'v': 3,
        'job': 'bill',
        'status': 'not_a_bill',
        'reads_left': 1,
      }).bill,
      isNull,
    );
    final good = _case('rates-with-gst');
    final bill = good['bill'] as Json;
    for (final bad in [
      {...good, 'v': 2},
      {...good, 'job': 'items'},
      {...good, 'lines': []},
      {
        ...good,
        'bill': {...bill, 'paid': true},
      },
      {
        ...good,
        'bill': {...bill, 'printed_total': '1,180'},
      },
      {
        ...good,
        'bill': {
          ...bill,
          'unclear': ['paid'],
        },
      },
    ]) {
      expect(() => BillPhotoReading.fromJson(bad), throwsFormatException);
    }
  });

  test('a GST bill with a box and free goods comes to its printed total', () {
    final p = _fill(_read('wholesale-gst-bill'), packs: ['25', null]);
    expect(_totals(p).difference, BigInt.zero);
    expect(p.lines.map((l) => l.quantityAdded), [50, 13]);
    expect(p.lines.first.product.purchasePrice, 18);
    expect(p.lines.first.bill!.rateIncludesTax, isFalse);
    expect(p.lines.last.product.purchaseBatchNo, 'B12');
    expect(p.lines.last.product.purchaseExpiry, DateTime(2028, 11, 30));
    expect(p.details.invoiceNumber, 'ST/1042');
    expect(p.details.roundOff, '-0.24');
    expect(p.date, DateTime(2026, 12, 21));
    expect(_marks(p), isEmpty);
    expect(_marks(p, 1), isEmpty);
    expect(p.details.unclear, isEmpty);
    // A bill is never taken as paid.
    expect(p.details.payment, PurchaseBillDetails.notRecorded);
  });

  test('rates that already have GST are told from the total', () {
    final p = _fill(_read('rates-with-gst'));
    expect(p.lines.single.bill!.rateIncludesTax, isTrue);
    expect(_totals(p).total, purchasePaise('1180'));
    expect(p.lines.single.product.purchasePrice, 100);
    expect(_marks(p), isEmpty);
  });

  test('without a total nobody can tell, so GST and the total are asked', () {
    final p = _fill(_read('rates-with-gst', bill: {'printed_total': null}));
    expect(_marks(p), ['gst_percent']);
    expect(p.details.unclear, ['printed_total']);
  });

  group('no wrong number is left unmarked', () {
    for (final (field, value) in [
      ('quantity', '3'),
      ('quantity', '20'),
      ('rate', '460'),
      ('rate', '45'),
      ('amount', '990.00'),
    ]) {
      test('$field read as $value', () {
        final p = _fill(
          _read('wholesale-gst-bill', line: {field: value}),
          packs: ['25', null],
        );
        expect(_marks(p), containsAll(['quantity', 'rate']));
      });
    }

    test('wrong quantity and amount that agree still miss the total', () {
      final p = _fill(
        _read('wholesale-gst-bill', line: {'quantity': '3', 'amount': '1350'}),
        packs: ['25', null],
      );
      expect(
        purchaseBillProblem(
          p.details,
          _totals(p),
          supplier: 'A',
          date: DateTime(2026, 12, 24),
        ),
        isNotNull,
      );
    });

    test('a wrong total', () {
      final p = _fill(
        _read('wholesale-gst-bill', bill: {'printed_total': '1397.00'}),
        packs: ['25', null],
      );
      expect(_totals(p).difference, isNot(BigInt.zero));
    });

    test('a wrong GST rate', () {
      final p = _fill(
        _read('wholesale-gst-bill', line: {'gst_percent': '18'}),
        packs: ['25', null],
      );
      expect(_marks(p), contains('gst_percent'));
    });

    test('no amount and no total to check against', () {
      final p = _fill(
        _read(
          'text-on-the-bill-is-data',
          bill: {'printed_total': null},
          line: {'amount': null},
        ),
      );
      expect(_marks(p), containsAll(['quantity', 'rate']));
    });
  });

  test('a number that was not read stays empty and blocks saving', () {
    final p = _fill(_read('handwritten-hindi'));
    expect(_marks(p), isEmpty);
    expect(p.lines.last.quantityAdded, 0);
    expect(p.lines.last.bill!.quantity, isNull);
    expect(p.lines.last.bill!.rate, '80');
    expect(_marks(p, 1), ['quantity']);
    final draft = PurchaseComposerDraft(
      uuid: 'd',
      shopId: 's',
      revision: 1,
      date: DateTime(2026, 12, 24),
      lines: p.lines,
      details: p.details,
    );
    expect(draft.problem, 'Check Item 1: quantity.');
  });

  test('a discount larger than the line does not crash', () {
    final p = _fill(
      _read('text-on-the-bill-is-data', line: {'discount': '90.00'}),
    );
    expect(p.lines.single.quantityAdded, 0);
    expect(_marks(p), containsAll(['quantity', 'rate']));
  });

  test('a rate for one piece beside boxes is seen from the amount', () {
    final p = _fill(
      _read(
        'text-on-the-bill-is-data',
        bill: {'printed_total': '900.00'},
        line: {
          'quantity': '2',
          'unit': 'Box',
          'pack_size': '25',
          'rate': '18',
          'amount': '900.00',
        },
      ),
      packs: ['25'],
    );
    expect(p.lines.single.quantityAdded, 50);
    expect(p.lines.single.product.purchasePrice, 18);
    expect(p.lines.single.bill!.rate, '450');
    expect(_marks(p), isEmpty);
  });

  test('a small round-off is filled, a larger gap is not', () {
    PhotoPurchase at(String total) => _fill(
      _read(
        'text-on-the-bill-is-data',
        bill: {'printed_total': total},
        line: {'rate': '5.03', 'amount': '50.30'},
      ),
    );
    expect(at('50.00').details.roundOff, '-0.30');
    expect(at('49.00').details.roundOff, isNull);
    expect(_totals(at('49.00')).difference, isNot(BigInt.zero));
  });

  test('GST that rounds differently at the foot still settles', () {
    final p = _fill(
      _read(
        'wholesale-gst-bill',
        bill: {'tax': '111.26', 'round_off': '-0.26'},
      ),
      packs: ['25', null],
    );
    expect(_totals(p).difference, BigInt.zero);
    expect(_marks(p), isEmpty);
  });

  test('GST is not added again to costs that already have it', () {
    final p = _fill(
      _read('wholesale-gst-bill'),
      packs: ['25', null],
      item: (i) => Product(
        id: i,
        uuid: '$i',
        name: 'Item $i',
        quantity: 0,
        purchaseTaxMode: PriceTaxMode.withTax,
      ),
    );
    expect(_totals(p).total, purchasePaise('1379'));
    expect(p.lines.first.product.purchasePrice, 18.9);
  });

  test('a cost far from the last one asks about the pack', () {
    final r = _read('wholesale-gst-bill');
    expect(
      _marks(_fill(r, item: (_) => _item('Salt', cost: 18))),
      contains('pack_size'),
    );
    expect(
      _marks(_fill(r, packs: ['25'], item: (_) => _item('Salt', cost: 18))),
      isEmpty,
    );
  });

  test('units: the same, convertible, remembered and unknown', () {
    PhotoFields line(String? unit, [String? size]) => _read(
      'rates-with-gst',
      line: {'unit': unit, 'pack_size': size},
    ).lines.single;
    expect(photoPack(line(null), 'pcs'), (size: null, ask: false));
    expect(photoPack(line('Nos'), 'pcs'), (size: null, ask: false));
    expect(photoPack(line('Doz'), 'pcs'), (size: '12', ask: false));
    expect(photoPack(line('KG'), 'g'), (size: '1000', ask: false));
    expect(photoPack(line('Box'), 'pcs'), (size: null, ask: true));
    expect(photoPack(line('Box', '25'), 'pcs'), (size: '25', ask: true));
    const last = (name: 'box', size: '25');
    expect(photoPack(line('Box'), 'pcs', last: last), (size: '25', ask: false));
    expect(photoPack(line('Box', '30'), 'pcs', last: last), (
      size: '30',
      ask: true,
    ));
  });

  test('only a certain name is matched, the rest is the owner’s choice', () {
    final catalog = [
      for (final (i, name) in [
        'Tata Salt 1kg',
        'Tata Salt Lite 1kg',
        'Dettol Soap',
      ].indexed)
        Product(id: i, uuid: 'u$i', name: name, quantity: 0),
    ];
    PhotoItemMatch match(String name, {String? supplier}) => matchPhotoItem(
      name,
      catalog: catalog,
      matcher: ItemMatcher(catalog),
      supplier: supplier,
      memory: PurchaseMemory(
        items: {PurchaseMemory.key('Sharma', 'DS 75'): 'u2'},
      ),
    );
    expect(match('TATA SALT 1KG').sure?.uuid, 'u0');
    expect(match('Tata Salt').sure, isNull);
    expect(match('Tata Salt').options, hasLength(2));
    expect(match('DS 75', supplier: 'Sharma').sure?.uuid, 'u2');
    expect(match('DS 75').sure, isNull);
    expect(match('Colgate').options, isEmpty);
  });
}
