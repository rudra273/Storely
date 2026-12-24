import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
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

  group('Product inventory purchases', () {
    test(
      'merge import appends quantity for existing product identity',
      () async {
        final firstDate = DateTime(2026, 4, 20);
        final secondDate = DateTime(2026, 4, 25);

        final first = await db.mergeProducts([
          Product(
            itemCode: 'SKU-1',
            name: 'Cement Bag',
            mrp: 350,
            purchasePrice: 300,
            quantity: 10,
            supplier: 'Acme',
            source: ProductSource.imported,
          ),
        ], purchaseDate: firstDate);
        final second = await db.mergeProducts([
          Product(
            itemCode: 'SKU-1',
            name: 'Cement Bag',
            mrp: 360,
            purchasePrice: 310,
            quantity: 5,
            supplier: 'Acme',
            source: ProductSource.imported,
          ),
        ], purchaseDate: secondDate);

        final products = await db.getAllProducts();
        final rows = await _stockRows();

        expect(first.added, 1);
        expect(first.updated, 0);
        expect(second.added, 0);
        expect(second.updated, 1);
        expect(products, hasLength(1));
        expect(products.single.quantity, 15);
        expect(
          products.single.purchasePrice,
          closeTo(303.3333, 0.001),
        ); // weighted average
        expect(rows.map((row) => row['movement_type']), [
          'adjustment',
          'adjustment',
        ]);
        expect(rows.map((row) => row['notes']).toSet(), {'Item import'});
        // Stock the shop already had is not a purchase.
        expect(await _purchaseRows(), isEmpty);
        expect(await db.getPurchaseDocuments(), isEmpty);
      },
    );

    test('item import keeps settings the file does not give', () async {
      await db.insertProduct(
        Product(
          name: 'Soap',
          itemCode: 'S1',
          mrp: 45,
          purchasePrice: 30,
          quantity: 2,
          category: 'Bath',
          gstPercent: 18,
          purchaseTaxMode: PriceTaxMode.withTax,
        ),
      );
      const fileKey =
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      expect(await db.hasItemImport(fileKey), isFalse);
      await db.mergeProducts(
        [Product(name: 'soap', mrp: 36, purchasePrice: 36, quantity: 4)],
        unpriced: {0},
        fileKey: fileKey,
      );

      final soap = (await db.getAllProducts()).single;
      expect(soap.name, 'Soap');
      expect(soap.quantity, 6);
      expect(soap.purchasePrice, 34);
      expect(soap.sellingPrice, 45);
      expect(soap.category, 'Bath');
      expect(soap.gstPercent, 18);
      expect(soap.purchaseTaxMode, PriceTaxMode.withTax);
      expect(await db.hasItemImport(fileKey), isTrue);
    });

    test('a price the list does not give never changes the item', () async {
      Future<Product> soap() async => (await db.getAllProducts()).single;
      await db.insertProduct(
        Product(
          name: 'Soap',
          sellingPrice: 45,
          purchasePrice: 30,
          quantity: 10,
          unit: 'pcs',
          hsnCode: '3401',
          gstPercent: 18,
          printedMrp: 50,
        ),
      );
      // Stock without a cost: the average stays, and the stock is worth it.
      await db.mergeProducts([
        Product(name: 'Soap', sellingPrice: 0, purchasePrice: 0, quantity: 5),
      ]);
      var item = await soap();
      expect((item.quantity, item.purchasePrice), (15, 30));
      expect((item.sellingPrice, item.printedMrp), (45, 50));
      expect((item.gstPercent, item.hsnCode, item.unit), (18, '3401', 'pcs'));
      expect((await _stockRows()).last['unit_cost'], 30);

      // Prices alone: no stock movement, and no new cost for old stock.
      final before = (await _stockRows()).length;
      await db.mergeProducts([
        Product(name: 'Soap', sellingPrice: 48, purchasePrice: 36, quantity: 0),
      ]);
      item = await soap();
      expect((item.quantity, item.purchasePrice), (15, 30));
      expect(item.sellingPrice, 48);
      expect(await _stockRows(), hasLength(before));
    });

    test('an unknown cost does not pull a later one down', () async {
      await db.mergeProducts([
        Product(name: 'Tea', sellingPrice: 60, purchasePrice: 0, quantity: 10),
      ]);
      expect((await db.getAllProducts()).single.purchasePrice, 0);
      await db.mergeProducts([
        Product(name: 'Tea', sellingPrice: 0, purchasePrice: 40, quantity: 5),
      ]);
      final tea = (await db.getAllProducts()).single;
      expect((tea.purchasePrice, tea.quantity, tea.sellingPrice), (40, 15, 60));
    });

    test(
      'a row goes to the item the owner chose, or nothing is saved',
      () async {
        await db.insertProduct(
          Product(
            name: 'Tata Salt 1kg',
            sellingPrice: 28,
            quantity: 0,
            purchasePrice: 20,
          ),
        );
        final salt = (await db.getAllProducts()).single;
        final rows = [
          Product(
            name: 'Namak',
            sellingPrice: 30,
            quantity: 0,
            purchasePrice: 0,
          ),
          Product(
            name: 'Rice',
            sellingPrice: 52,
            quantity: 0,
            purchasePrice: 0,
          ),
        ];
        await expectLater(
          db.mergeProducts(rows, targets: {1: 'gone'}),
          throwsStateError,
        );
        expect((await db.getAllProducts()).single.sellingPrice, 28);
        final result = await db.mergeProducts(rows, targets: {0: salt.uuid});
        expect((result.added, result.updated), (1, 1));
        final items = {for (final p in await db.getAllProducts()) p.name: p};
        expect(items.keys, unorderedEquals(['Tata Salt 1kg', 'Rice']));
        expect(items['Tata Salt 1kg']!.sellingPrice, 30);
        expect(await _stockRows(), isEmpty);
      },
    );

    test('same purchase batch is flagged as possible duplicate', () async {
      final purchaseDate = DateTime(2026, 4, 25);
      final otherDate = DateTime(2026, 4, 26);
      final products = [
        Product(
          name: 'Notebook',
          mrp: 50,
          purchasePrice: 40,
          quantity: 12,
          supplier: 'Paper Co',
          source: ProductSource.imported,
        ),
      ];

      final first = await db.mergeProducts(
        products,
        purchaseDate: purchaseDate,
      );
      final duplicate = await db.wouldImportDuplicate(
        products,
        purchaseDate: purchaseDate,
      );
      final duplicateDifferentDate = await db.previewImportDuplicate(
        products,
        purchaseDate: otherDate,
      );
      final second = await db.mergeProducts(
        products,
        purchaseDate: purchaseDate,
      );

      expect(first.possibleDuplicate, isFalse);
      expect(duplicate, isTrue);
      expect(duplicateDifferentDate.possibleDuplicate, isFalse);
      expect(duplicateDifferentDate.duplicateOnDifferentDate, isTrue);
      expect(second.possibleDuplicate, isTrue);
    });

    test('an import never changes a unit without an answer', () async {
      Product row(String? unit, {double quantity = 5}) => Product(
        name: 'Rice',
        sellingPrice: 60,
        purchasePrice: 50,
        quantity: quantity,
        unit: unit,
      );
      Future<Product> rice() async => (await db.getAllProducts()).single;
      await db.mergeProducts([row('kg', quantity: 12)]);

      // Another name of the same unit, or no unit, asks nothing.
      expect(await db.importUnitChanges([row('Kgs'), row(null)]), isEmpty);
      await db.mergeProducts([row('Kgs', quantity: 1)]);
      expect((await rice()).unit, 'kg');
      expect((await rice()).quantity, 13);

      // Grams, a dozen and pieces are other units, and nothing is half saved.
      final asked = await db.importUnitChanges([
        row('kg'),
        row('g'),
        row('pcs'),
      ]);
      expect(asked.keys, [1, 2]);
      await expectLater(
        db.mergeProducts([
          Product(name: 'New', sellingPrice: 1, quantity: 1),
          row('pcs'),
        ]),
        throwsStateError,
      );
      expect((await rice()).quantity, 13);

      await db.mergeProducts([row('pcs')], changeUnit: {0: false});
      expect((await rice()).unit, 'kg');
      await db.mergeProducts([row('pcs')], changeUnit: {0: true});
      expect((await rice()).unit, 'pcs');
      expect((await rice()).quantity, 23);
    });

    test('a file with one new item in two units is refused', () async {
      await expectLater(
        db.mergeProducts([
          Product(name: 'Oil', sellingPrice: 9, quantity: 1, unit: 'l'),
          Product(name: 'Oil', sellingPrice: 9, quantity: 4, unit: 'pcs'),
        ]),
        throwsStateError,
      );
      expect(await db.getAllProducts(), isEmpty);
    });

    test(
      'duplicate rows in one import keep one stock movement per row',
      () async {
        final result = await db.mergeProducts([
          Product(
            itemCode: 'SKU-1',
            name: 'Cement Bag',
            mrp: 350,
            purchasePrice: 300,
            quantity: 10,
          ),
          Product(
            itemCode: 'SKU-1',
            name: 'Cement Bag',
            mrp: 360,
            purchasePrice: 310,
            quantity: 5,
          ),
        ], purchaseDate: DateTime(2026, 4, 25));

        final products = await db.getAllProducts();
        final rows = await _stockRows();

        expect(result.added, 1);
        expect(products.single.quantity, 15);
        expect(
          products.single.purchasePrice,
          closeTo(303.3333, 0.001),
        ); // weighted average
        expect(rows, hasLength(2));
        expect(rows.map((row) => row['quantity_delta']), [10, 5]);
        expect(rows.map((row) => row['import_row_number']), [1, 2]);
      },
    );

    test('purchase date filter returns products bought on that date', () async {
      final firstDate = DateTime(2026, 4, 20);
      final secondDate = DateTime(2026, 4, 25);
      ProductPurchaseCommit bought(Product product, {Product? restock}) =>
          ProductPurchaseCommit(
            product: product,
            quantityAdded: product.quantity,
            restockTarget: restock,
          );
      await db.commitProductPurchaseBatch([
        bought(Product(name: 'Item A', mrp: 10, purchasePrice: 8, quantity: 2)),
        bought(
          Product(name: 'Item B', mrp: 20, purchasePrice: 15, quantity: 3),
        ),
      ], purchaseDate: firstDate);
      final itemB = (await db.getAllProducts()).singleWhere(
        (p) => p.name == 'Item B',
      );
      await db.commitProductPurchaseBatch([
        bought(itemB.copyWith(purchasePrice: 16, quantity: 4), restock: itemB),
      ], purchaseDate: secondDate);

      final products = await db.getAllProducts();
      final byName = {
        for (final product in products) product.name: product.id!,
      };
      final firstDateIds = await db.getProductIdsPurchasedOn(firstDate);
      final secondDateIds = await db.getProductIdsPurchasedOn(secondDate);

      expect(firstDateIds, {byName['Item A'], byName['Item B']});
      expect(secondDateIds, {byName['Item B']});
    });

    test(
      'purchase batch uses selected purchase date for new products',
      () async {
        final purchaseDate = DateTime(2026, 4, 20);

        final count = await db.commitProductPurchaseBatch([
          ProductPurchaseCommit(
            product: Product(
              name: 'Batch Item',
              mrp: 25,
              purchasePrice: 20,
              quantity: 6,
              createdAt: DateTime(2026, 5, 1),
            ),
            quantityAdded: 6,
          ),
        ], purchaseDate: purchaseDate);

        final products = await db.getAllProducts();
        final summaries = await db.getProductPurchaseSummaries();
        final purchasedIds = await db.getProductIdsPurchasedOn(purchaseDate);

        expect(count, 1);
        expect(products, hasLength(1));
        expect(purchasedIds, {products.single.id});
        expect(summaries[products.single.id]!.lastPurchaseDate, purchaseDate);
      },
    );

    test('purchase batch rolls back all products if one write fails', () async {
      final purchaseDate = DateTime(2026, 4, 20);
      final fixedUuid = 'fixed-product-uuid';

      expect(
        () => db.commitProductPurchaseBatch([
          ProductPurchaseCommit(
            product: Product(
              uuid: fixedUuid,
              name: 'First Item',
              mrp: 25,
              purchasePrice: 20,
              quantity: 6,
            ),
            quantityAdded: 6,
          ),
          ProductPurchaseCommit(
            product: Product(
              uuid: fixedUuid,
              name: 'Second Item',
              mrp: 30,
              purchasePrice: 22,
              quantity: 4,
            ),
            quantityAdded: 4,
          ),
        ], purchaseDate: purchaseDate),
        throwsA(isA<DatabaseException>()),
      );

      expect(await db.getAllProducts(), isEmpty);
      expect(await _stockRows(), isEmpty);
    });

    test('editing an item never changes its stock', () async {
      final productId = await db.insertProduct(
        Product(name: 'Adjust Me', mrp: 100, purchasePrice: 80, quantity: 10),
      );
      final product = await db.getProductById(productId);

      await db.updateProduct(product!.copyWith(name: 'Renamed', quantity: 7));

      final updated = await db.getProductById(productId);
      expect(updated!.name, 'Renamed');
      expect(updated.quantity, 10);
      expect((await _stockRows()).single['notes'], 'Opening stock');
    });

    test(
      'stale guarded product edit preserves fresh master and stock',
      () async {
        final id = await db.insertProduct(
          Product(
            name: 'Concurrent rice',
            mrp: 60,
            purchasePrice: 40,
            quantity: 10,
          ),
        );
        final opened = (await db.getProductById(id))!;
        await db.updateProduct(
          opened.copyWith(name: 'Fresh rice'),
          expectedUpdatedAt: opened.updatedAt,
        );
        final fresh = (await db.getProductById(id))!;
        final movementsBefore = await _stockRows();
        await expectLater(
          db.updateProduct(
            opened.copyWith(name: 'Stale edit', quantity: 12),
            expectedUpdatedAt: opened.updatedAt,
          ),
          throwsStateError,
        );
        final after = (await db.getProductById(id))!;
        expect(after.name, 'Fresh rice');
        expect(after.quantity, 10);
        expect(after.updatedAt, fresh.updatedAt);
        expect(await _stockRows(), movementsBefore);
        expect(
          opened.name,
          'Concurrent rice',
        ); // Failed save does not mutate editor input.
        await db.updateProduct(
          fresh.copyWith(name: 'Reviewed rice'),
          expectedUpdatedAt: fresh.updatedAt.toLocal(),
        );
        expect((await db.getProductById(id))!.name, 'Reviewed rice');
      },
    );

    test(
      'guarded edit refuses a product from a different active shop',
      () async {
        final id = await db.insertProduct(
          Product(name: 'Foreign rice', mrp: 60, quantity: 10),
        );
        final opened = (await db.getProductById(id))!;
        final sql = await db.database;
        await sql.update(
          'products',
          {'shop_id': 'another-shop'},
          where: 'id = ?',
          whereArgs: [id],
        );
        await expectLater(
          db.updateProduct(
            opened.copyWith(name: 'Wrong tenant'),
            expectedUpdatedAt: opened.updatedAt,
          ),
          throwsStateError,
        );
        expect(
          (await sql.query(
            'products',
            where: 'id = ?',
            whereArgs: [id],
          )).single['name'],
          'Foreign rice',
        );
      },
    );

    test('duplicate product code and barcode are rejected', () async {
      await db.insertProduct(
        Product(
          name: 'Original',
          itemCode: 'SKU-1',
          barcode: 'BAR-1',
          mrp: 100,
          purchasePrice: 80,
          quantity: 1,
        ),
      );

      expect(
        () => db.insertProduct(
          Product(
            name: 'Duplicate Code',
            itemCode: 'SKU-1',
            mrp: 100,
            purchasePrice: 80,
            quantity: 1,
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
      expect(
        () => db.insertProduct(
          Product(
            name: 'Duplicate Barcode',
            barcode: 'BAR-1',
            mrp: 100,
            purchasePrice: 80,
            quantity: 1,
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('replace import only replaces imported identities', () async {
      await db.insertProduct(
        Product(name: 'Keep Me', mrp: 100, purchasePrice: 80, quantity: 7),
      );
      await db.insertProduct(
        Product(name: 'Replace Me', mrp: 50, purchasePrice: 40, quantity: 10),
      );

      final count = await db.replaceAllProducts([
        Product(name: 'Replace Me', mrp: 60, purchasePrice: 45, quantity: 3),
        Product(name: 'New Item', mrp: 20, purchasePrice: 15, quantity: 2),
      ], purchaseDate: DateTime(2026, 4, 25));

      final products = await db.getAllProducts();
      final byName = {for (final product in products) product.name: product};

      expect(count, 2);
      expect(products, hasLength(3));
      expect(byName['Keep Me']!.quantity, 7);
      expect(byName['Replace Me']!.quantity, 3);
      expect(byName['Replace Me']!.purchasePrice, 45);
      expect(byName['New Item']!.quantity, 2);
    });

    test(
      'replace import keeps stock history and records a stocktake delta',
      () async {
        await db.insertProduct(
          Product(name: 'Replace Me', mrp: 50, purchasePrice: 40, quantity: 10),
        );

        await db.replaceAllProducts([
          Product(name: 'Replace Me', mrp: 60, purchasePrice: 45, quantity: 3),
        ], purchaseDate: DateTime(2026, 4, 25));

        final products = await db.getAllProducts();
        final summaries = await db.getProductPurchaseSummaries();
        final rows = await _purchaseRows();
        final stockRows = await _stockRows();

        expect(products.single.quantity, 3);
        // Opening stock is kept in the history, but it was not bought.
        expect(summaries, isEmpty);
        expect(rows, isEmpty);
        expect(stockRows, hasLength(2));
        expect(stockRows.first['movement_type'], 'adjustment');
        expect(stockRows.first['notes'], 'Opening stock');
        expect(stockRows.first['quantity_delta'], 10);
        expect(stockRows.last['movement_type'], 'stocktake');
        expect(stockRows.last['quantity_delta'], -7);
      },
    );

    test('purchase movements retain supplier for analytics', () async {
      await db.commitProductPurchaseBatch(
        [
          ProductPurchaseCommit(
            product: Product(
              name: 'Supplier Item',
              mrp: 100,
              purchasePrice: 80,
              quantity: 4,
            ),
            quantityAdded: 4,
          ),
        ],
        purchaseDate: DateTime(2026, 4, 25),
        usePurchaseSupplier: true,
        purchaseSupplier: 'Acme',
      );

      final rows = await db.kpiTopSuppliers();

      expect(rows, hasLength(1));
      expect(rows.single['name'], 'Acme');
      expect(rows.single['units_received'], 4);
      expect(rows.single['value_received'], 320);
    });

    test('cloud import compares parsed timestamps instead of text', () async {
      final productId = await db.insertProduct(
        Product(name: 'Synced Item', mrp: 100, purchasePrice: 80, quantity: 5),
      );
      final database = await db.database;
      await database.update(
        'products',
        {'updated_at': '2026-04-30T11:30:00.000'},
        where: 'id = ?',
        whereArgs: [productId],
      );
      final rows = await db.cloudExportRows('products');
      final cloudRow = Map<String, dynamic>.from(rows.single)
        ..['name'] = 'Synced Item (cloud)'
        ..['updated_at'] = '2026-04-30T06:01:00.000Z';

      await db.cloudImportRows('products', [cloudRow]);

      final product = await db.getProductById(productId);
      expect(product!.name, 'Synced Item (cloud)');
    });
  });

  test('re-importing the same purchase file is detected', () async {
    final date = DateTime(2026, 10, 20);
    final rows = [
      Product(
        name: 'Atta 5kg',
        sellingPrice: 271.4,
        purchasePrice: 230,
        quantity: 4,
        source: ProductSource.imported,
      ),
    ];
    expect(await db.wouldImportDuplicate(rows, purchaseDate: date), isFalse);

    await db.commitProductPurchaseBatch(
      [ProductPurchaseCommit(product: rows.single, quantityAdded: 4)],
      purchaseDate: date,
      importedRows: rows,
    );

    expect(await db.wouldImportDuplicate(rows, purchaseDate: date), isTrue);
    // Same file on another day is still flagged.
    expect(
      await db.wouldImportDuplicate(rows, purchaseDate: DateTime(2026, 10, 21)),
      isTrue,
    );
  });

  group('Inventory controls', () {
    test('weighted average cost', () {
      expect(
        weightedAverageCost(
          onHand: 10,
          currentCost: 100,
          added: 10,
          addedCost: 120,
        ),
        110,
      );
      // Nothing on hand (or negative): the new cost wins.
      expect(
        weightedAverageCost(
          onHand: -2,
          currentCost: 50,
          added: 4,
          addedCost: 60,
        ),
        60,
      );
      expect(
        weightedAverageCost(
          onHand: 5,
          currentCost: 50,
          added: 0,
          addedCost: 60,
        ),
        50,
      );
    });

    test('stock adjustment keeps the cost and its note', () async {
      final id = await db.insertProduct(
        Product(name: 'Milk', mrp: 30, purchasePrice: 25, quantity: 10),
      );

      await db.adjustStock(id, delta: -2);
      await db.adjustStock(id, delta: 1, note: 'Returned unopened');

      final product = await db.getProductById(id);
      expect(product!.quantity, 9);
      expect(product.purchasePrice, 25);
      final movements = await db.getStockMovementsForProduct(id);
      final adjustments = movements
          .where((m) => m.movementType == StockMovementType.adjustment)
          .where((m) => m.notes != 'Opening stock')
          .toList();
      expect(adjustments.map((m) => m.quantityDelta).toSet(), {-2, 1});
      expect(adjustments.map((m) => m.notes).toSet(), {
        null,
        'Returned unopened',
      });
    });

    test('reorder level and untracked products for low stock', () async {
      await db.insertProduct(
        Product(name: 'Rice', mrp: 60, quantity: 8, reorderLevel: 10),
      );
      await db.insertProduct(Product(name: 'Sugar', mrp: 45, quantity: 8));
      await db.insertProduct(
        Product(name: 'Tailoring', mrp: 200, quantity: 0, trackStock: false),
      );

      final products = {for (final p in await db.getAllProducts()) p.name: p};
      expect(products['Rice']!.isLowStock(5), isTrue);
      expect(products['Sugar']!.isLowStock(5), isFalse);
      expect(products['Tailoring']!.isLowStock(5), isFalse);
      expect(products['Tailoring']!.trackStock, isFalse);

      final low = await db.kpiLowStockProducts(threshold: 5);
      expect(low.map((r) => r['name']), ['Rice']);
      expect(await db.kpiOutOfStockCount(), 0);
    });
  });
}

Future<List<Map<String, Object?>>> _purchaseRows() async {
  final database = await DatabaseHelper.instance.database;
  return database.query(
    'stock_movements',
    where: 'movement_type = ? AND deleted_at IS NULL',
    whereArgs: ['purchase'],
    orderBy: 'id ASC',
  );
}

Future<List<Map<String, Object?>>> _stockRows() async {
  final database = await DatabaseHelper.instance.database;
  return database.query('stock_movements', orderBy: 'id ASC');
}
