import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/ai/ai_messages.dart';
import 'package:storely/services/ai/item_match.dart';

void main() {
  var id = 0;
  Product item(String name, String unit, {String? barcode}) => Product(
    id: ++id,
    name: name,
    unit: unit,
    barcode: barcode,
    sellingPrice: 10,
    quantity: 9,
  );
  final shop = ItemMatcher([
    item('Lux Bath Soap 100g', 'pcs'),
    item('Lifebuoy Soap', 'pcs'),
    item('Dettol Soap 75g', 'pcs'),
    item('Colgate Toothpaste', 'pcs'),
    item('Surf Excel 1kg', 'pack'),
    item('Parle-G Biscuit', 'pcs'),
    item('Amul Milk 500ml', 'pack'),
    item('Tata Salt', 'pack'),
    item('Sugar', 'kg'),
    item('Basmati Rice', 'kg'),
    item('Coke', 'pcs', barcode: '8901'),
  ]);
  ItemMatch find(
    String said, {
    String unit = 'catalog',
    List<String> names = const [],
  }) => shop.find(SpokenItem('op', said, unit, 1, names: names));
  List<String> options(
    String said, {
    String unit = 'catalog',
    List<String> names = const [],
  }) => [for (final p in find(said, unit: unit, names: names).options) p.name];

  test('a Hindi word offers every brand and never adds one by itself', () {
    for (final said in ['sabun', 'साबुन']) {
      final match = find(said, names: ['soap', 'bath soap']);
      expect(match.sure, isNull);
      expect(match.options.map((p) => p.name), {
        'Lux Bath Soap 100g',
        'Lifebuoy Soap',
        'Dettol Soap 75g',
      });
    }
  });

  test('the closest brand comes first and similar items follow', () {
    expect(options('lux soap', unit: 'pc'), [
      'Lux Bath Soap 100g',
      'Dettol Soap 75g',
      'Lifebuoy Soap',
    ]);
    expect(options('lux soap', unit: 'pc').first, 'Lux Bath Soap 100g');
  });

  test('spelling, plurals, joined words and pack sizes still match', () {
    expect(options('colget').first, 'Colgate Toothpaste');
    expect(options('lifeboy').first, 'Lifebuoy Soap');
    expect(options('biscuits').first, 'Parle-G Biscuit');
    expect(options('tooth paste').first, 'Colgate Toothpaste');
    expect(options('parle g').first, 'Parle-G Biscuit');
    expect(options('surf 1 kg').first, 'Surf Excel 1kg');
    expect(
      options('amul doodh', names: ['Amul milk']).first,
      'Amul Milk 500ml',
    );
  });

  test('another unit is offered but never added without asking', () {
    final match = find('parle g biscuit', unit: 'pack');
    expect(match.options.first.name, 'Parle-G Biscuit');
    expect(match.sure, isNull);
    expect(find('sugar', unit: 'pack').sure, isNull);
  });

  test('only one exact name is added directly', () {
    expect(find('sugar', unit: 'kg').sure?.name, 'Sugar');
    expect(find('chini', unit: 'kg', names: ['sugar']).sure?.name, 'Sugar');
    expect(find('8901').sure?.name, 'Coke');
    // A looser second guess never counts as the exact name.
    expect(find('meetha', names: ['jaggery', 'sugar']).sure, isNull);
    final brown = ItemMatcher([item('Sugar', 'kg'), item('Brown Sugar', 'kg')]);
    const said = SpokenItem('op', 'sugar', 'kg', 1);
    expect(brown.find(said).sure, isNull);
    expect(brown.find(said).options.first.name, 'Sugar');
    final twins = ItemMatcher([item('Sugar', 'kg'), item('sugar', 'kg')]);
    expect(twins.find(said).sure, isNull);
  });

  test('unrelated items and bare sizes are not offered', () {
    expect(options('tamatar', names: ['tomato']), isEmpty);
    expect(options('1 kg'), isEmpty);
    expect(options('ghee 1kg'), isEmpty);
  });

  test('a large catalog is searched quickly', () {
    final large = ItemMatcher([
      for (var i = 0; i < 5000; i++)
        item('Brand$i Washing Powder ${i}g', 'pcs'),
    ]);
    final watch = Stopwatch()..start();
    large.find(
      const SpokenItem(
        'op',
        'surf',
        'pc',
        1,
        names: ['washing powder', 'soap'],
      ),
    );
    expect(watch.elapsedMilliseconds, lessThan(1000));
  });

  group('the only item that fits', () {
    final kirana = ItemMatcher([
      item('Aashirvaad Atta 5kg', 'pcs'),
      item('Tata Salt 1kg', 'pcs'),
      item('Salt', 'kg'),
      item('Maggi Noodles 70g', 'pcs'),
      item('Parle-G 5', 'pcs'),
      item('Parle-G 10', 'pcs'),
      item('Salted Chips', 'pcs'),
      item('Good Day Biscuit', 'pcs'),
    ]);
    ItemMatch say(String said, String unit, [List<String> names = const []]) =>
        kirana.find(SpokenItem('x', said, unit, 2, names: names));

    test('is likely, never sure', () {
      for (final (said, unit, names, item) in [
        ('maggi', 'pc', ['Maggi'], 'Maggi Noodles 70g'),
        ('Maggi', 'pack', <String>[], 'Maggi Noodles 70g'),
        ('atta', 'pc', ['Atta', 'Wheat Flour'], 'Aashirvaad Atta 5kg'),
        ('tata namak', 'pc', ['Tata Salt'], 'Tata Salt 1kg'),
      ]) {
        final match = say(said, unit, names);
        expect(match.sure, isNull, reason: said);
        expect(match.likely?.name, item, reason: said);
      }
    });

    test('the best guesses are offered, without unrelated items', () {
      List<String> offer(String said, List<String> names) => [
        for (final p in say(said, 'pack', names).offer) p.name,
      ];
      // What the model sent on 26 Dec 2026.
      final five = say('Parle-G ₹5 वाला', 'pack', [
        'Parle G 5 rs',
        'Parle G 5 rupees',
        'Parle G biscuit',
      ]);
      expect((five.sure, five.likely), (null, null));
      expect(five.close, isEmpty);
      expect([for (final p in five.offer) p.name], ['Parle-G 5', 'Parle-G 10']);
      expect(
        offer('Parle-G', ['Parle-G', 'biscuit']),
        unorderedEquals(['Parle-G 5', 'Parle-G 10']),
      );
      // The looser name helps when the item's own name finds nothing.
      expect(offer('Marie', ['Marie', 'biscuit']), ['Good Day Biscuit']);
      expect(offer('magi', ['Magi']), ['Maggi Noodles 70g']);
      expect(offer('Pepsi', ['Pepsi', 'cold drink']), isEmpty);
    });

    test('is not guessed from a rival, a unit, a spelling or a loose name', () {
      final parle = say('Parle-G', 'pc');
      expect(parle.likely, isNull);
      expect([
        for (final p in parle.close) p.name,
      ], unorderedEquals(['Parle-G 5', 'Parle-G 10']));
      // A looser name after an exact one does not bring the other size back.
      final five = say('Parle-G 5 rupees wala', 'pc', ['Parle-G 5', 'Parle-G']);
      expect(five.likely?.name, 'Parle-G 5');
      expect([for (final p in five.close) p.name], ['Parle-G 5']);
      // Said loosely first: still a question.
      expect(say('Parle-G', 'pc', ['Parle-G', 'Parle-G 5']).likely, isNull);
      expect(say('atta', 'kg').likely, isNull);
      expect(say('magi', 'pc').likely, isNull);
      expect(say('noodle soup', 'pc').likely, isNull);
      expect(say('sevai', 'pc', ['Vermicelli', 'Noodles']).likely, isNull);
      expect(say('5', 'pc').likely, isNull);
    });
  });
}
