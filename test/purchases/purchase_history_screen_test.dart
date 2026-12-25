import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/product_purchase.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/purchase_history_screen.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  setUpAll(initTestDatabase);
  setUp(() async {
    await db.close();
    DatabaseHelper.databaseFileName = 'purchase-history-ui.db';
    await deleteDatabase(
      p.join(await getDatabasesPath(), DatabaseHelper.databaseFileName),
    );
  });
  tearDown(() async {
    db.isAdminMutationAllowed = null;
    await db.close();
    await deleteDatabase(
      p.join(await getDatabasesPath(), DatabaseHelper.databaseFileName),
    );
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  test('purchases of one day list the last saved first', () async {
    for (var i = 1; i <= 6; i++) {
      await db.commitProductPurchaseBatch([
        ProductPurchaseCommit(
          quantityAdded: 1,
          product: Product(name: 'Item $i', purchasePrice: 5, quantity: 1),
        ),
      ], purchaseDate: DateTime(2026, 1, 1));
      await Future<void>.delayed(const Duration(milliseconds: 2));
    }
    final documents = await db.getPurchaseDocuments();
    expect(
      [for (final d in documents) d.items.single['product_name']],
      [for (var i = 6; i >= 1; i--) 'Item $i'],
    );
  });

  testWidgets('narrow history shows queued totals and original line details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.runAsync(() async {
      await db.commitProductPurchaseBatch([
        ProductPurchaseCommit(
          quantityAdded: 3,
          product: Product(
            name: 'Tea',
            purchasePrice: 2.5,
            quantity: 3,
            unit: 'pcs',
          ),
        ),
      ], purchaseDate: DateTime(2026, 1, 1));
    });
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PurchaseHistoryScreen(),
      ),
    );
    for (
      var i = 0;
      i < 10 && find.text('No supplier').evaluate().isEmpty;
      i++
    ) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    // On the row and as the total of its month.
    expect(find.text('₹7.50'), findsNWidgets(2));
    expect(find.text('January 2026'), findsOneWidget);
    expect(find.text('1 Jan 2026'), findsOneWidget);
    expect(find.text('Payment not noted'), findsOneWidget);
    expect(find.text('Waiting to sync'), findsOneWidget);
    await tester.tap(find.text('To pay'));
    await tester.pump();
    expect(find.text('No supplier'), findsNothing);
    await tester.tap(find.text('All'));
    await tester.enterText(find.byType(TextField), 'tea');
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('No supplier'));
    await tester.pumpAndSettle();
    expect(find.text('Purchase'), findsOneWidget);
    expect(find.textContaining('Tea'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'staff route hides purchase costs without a failed database future',
    (tester) async {
      db.isAdminMutationAllowed = () => false;
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PurchaseHistoryScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Purchase history is available to owners and admins.'),
        findsOneWidget,
      );
      expect(find.byType(ListTile), findsNothing);
      expect(find.text('New purchase'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Purchases owns New purchase while Items and Create Item stay decoupled',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PurchaseHistoryScreen(),
        ),
      );
      for (
        var i = 0;
        i < 20 && find.text('New purchase').evaluate().isEmpty;
        i++
      ) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump();
      }
      expect(find.text('Purchases'), findsOneWidget);
      expect(find.text('New purchase'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ProductsScreen(),
        ),
      );
      for (var i = 0; i < 10 && find.text('Add item').evaluate().isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 30)),
        );
        await tester.pump();
      }
      expect(find.text('Add purchase'), findsNothing);
      expect(find.text('New purchase / import'), findsNothing);
      expect(find.byTooltip('Purchase history'), findsNothing);

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ItemFormScreen(
            categories: const [],
            units: const ['pcs'],
            scanBarcode: (_) async => null,
          ),
        ),
      );
      await settleIo(tester);
      expect(find.textContaining('Full purchase entry'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      await settleIo(tester);
      expect(tester.takeException(), isNull);
    },
  );
}
