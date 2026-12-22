import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/godown.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/product_purchase.dart';

import '../support/test_database.dart';

void main() {
  late DatabaseHelper db;

  setUpAll(initTestDatabase);

  setUp(() async {
    db = DatabaseHelper.instance;
    await resetTestDatabase();
  });

  tearDown(() async {
    await resetTestDatabase();
  });

  Future<Map<String, double>> stockByName(int productId) async => {
    for (final entry in await db.getGodownStock(productId))
      entry.godown.name: entry.quantity,
  };

  test('a shop starts with one default "Main godown"', () async {
    final godowns = await db.getGodowns();
    expect(godowns.map((g) => g.name), [Godown.defaultName]);
    expect(godowns.single.isDefault, isTrue);
  });

  test(
    'opening stock, adjustments and transfers are tracked per godown',
    () async {
      final back = await db.addGodown('Back store');
      final id = await db.insertProduct(
        Product(
          name: 'Rice',
          sellingPrice: 60,
          purchasePrice: 50,
          quantity: 10,
        ),
      );
      expect(await stockByName(id), {'Main godown': 10, 'Back store': 0});

      await db.adjustStock(id, delta: 5, godownUuid: back.uuid);
      final main = (await db.getGodowns()).firstWhere((g) => g.isDefault);
      await db.transferStock(
        id,
        fromGodownUuid: main.uuid,
        toGodownUuid: back.uuid,
        quantity: 4,
      );

      expect(await stockByName(id), {'Main godown': 6, 'Back store': 9});
      expect((await db.getProductById(id))!.quantity, 15);
      final transfers = (await db.getStockMovementsForProduct(
        id,
      )).where((m) => m.movementType == StockMovementType.transfer).toList();
      expect(transfers.map((m) => m.quantityDelta).toSet(), {-4, 4});
      expect(transfers.map((m) => m.sourceDocumentUuid).toSet(), hasLength(1));
    },
  );

  test('changing the default godown never moves past stock', () async {
    final back = await db.addGodown('Back store');
    final id = await db.insertProduct(
      Product(name: 'Oil', sellingPrice: 120, purchasePrice: 100, quantity: 8),
    );
    await db.setDefaultGodown(back.uuid);
    await db.adjustStock(id, delta: 2);

    expect(await stockByName(id), {'Back store': 2, 'Main godown': 8});
  });

  test(
    'a sale takes from the default godown and a void returns it there',
    () async {
      final back = await db.addGodown('Back store');
      final id = await db.insertProduct(
        Product(name: 'Soap', sellingPrice: 40, purchasePrice: 30, quantity: 5),
      );
      final product = (await db.getProductById(id))!;
      await db.setDefaultGodown(back.uuid);
      await db.adjustStock(id, delta: 3);

      final billId = await db.insertBill(
        Bill(customerName: 'Asha', totalAmount: 80, itemCount: 1),
        [
          BillItem(
            productId: id,
            productUuid: product.uuid,
            productName: 'Soap',
            quantity: 2,
            sellingPriceSnapshot: 40,
          ),
        ],
      );
      expect(await stockByName(id), {'Back store': 1, 'Main godown': 5});

      // The default changes before the void: stock still goes back to the
      // godown the sale took it from.
      final main = (await db.getGodowns()).firstWhere((g) => !g.isDefault);
      await db.setDefaultGodown(main.uuid);
      await db.cancelBill(billId, reason: 'Wrong item');
      expect(await stockByName(id), {'Main godown': 5, 'Back store': 3});
    },
  );

  test('only an empty, non-default godown can be deleted', () async {
    final back = await db.addGodown('Back store');
    final main = (await db.getGodowns()).firstWhere((g) => g.isDefault);
    final id = await db.insertProduct(
      Product(name: 'Tea', sellingPrice: 10, purchasePrice: 8, quantity: 0),
    );
    await db.adjustStock(id, delta: 2, godownUuid: back.uuid);

    await expectLater(db.deleteGodown(main.uuid), throwsStateError);
    await expectLater(db.deleteGodown(back.uuid), throwsStateError);

    await db.adjustStock(id, delta: -2, godownUuid: back.uuid);
    await db.deleteGodown(back.uuid);
    expect((await db.getGodowns()).map((g) => g.name), ['Main godown']);
  });

  test(
    'only stock-tracked items move, and only between live godowns',
    () async {
      final back = await db.addGodown('Back store');
      final main = (await db.getGodowns()).firstWhere((g) => g.isDefault);
      final service = await db.insertProduct(
        Product(
          name: 'Repair',
          sellingPrice: 50,
          quantity: 0,
          itemType: ItemType.service,
        ),
      );
      final untracked = await db.insertProduct(
        Product(name: 'Bag', sellingPrice: 5, quantity: 3, trackStock: false),
      );
      final rice = await db.insertProduct(
        Product(name: 'Rice', sellingPrice: 60, quantity: 10),
      );
      Future<void> move(int id, String to) => db.transferStock(
        id,
        fromGodownUuid: main.uuid,
        toGodownUuid: to,
        quantity: 1,
      );
      await expectLater(move(service, back.uuid), throwsStateError);
      await expectLater(move(untracked, back.uuid), throwsStateError);
      await expectLater(move(rice, 'no-such-godown'), throwsStateError);
      expect(await stockByName(rice), {'Main godown': 10, 'Back store': 0});
    },
  );

  test('godown names are unique per shop', () async {
    await db.addGodown('Back store');
    await expectLater(db.addGodown('back store'), throwsStateError);
  });
}
