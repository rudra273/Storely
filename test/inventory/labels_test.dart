import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/kpi_widgets.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/qr_sheet_screen.dart';
import 'package:storely/theme/app_theme.dart';
import 'package:storely/utils/pdf_generator.dart';

import '../support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);

  setUp(() async {
    await resetTestDatabase();
  });

  tearDown(() async {
    await resetTestDatabase();
  });

  test('short codes only for products without barcode or code', () async {
    final a = await db.insertProduct(
      Product(name: 'Loose rice', mrp: 50, quantity: 1),
    );
    final b = await db.insertProduct(
      Product(name: 'Soap', mrp: 30, quantity: 1, barcode: '8901234567890'),
    );
    expect(await db.assignShortCodes([a, b]), 1);
    final rice = (await db.getProductById(a))!;
    expect(rice.productCode, matches(RegExp(r'^P[0-9A-F]{7}$')));
    expect(PdfGenerator.barcodeData(rice), rice.productCode);
    expect((await db.getProductById(b))!.productCode, isNull);

    // The scanner finds it by the short code.
    final found = await db.findProductForBilling(
      itemCode: rice.productCode,
      barcode: rice.productCode,
      name: rice.productCode!,
    );
    expect(found!.id, a);
    // Running again changes nothing.
    expect(await db.assignShortCodes([a, b]), 0);
  });

  test('copies and layouts decide the page count', () async {
    final p = Product(
      name: 'चाय पत्ती',
      mrp: 110,
      printedMrp: 120,
      quantity: 3,
    );
    final requests = [
      LabelRequest(p, 5),
      LabelRequest(p.copyWith(name: 'Tea'), 0),
    ];
    expect(PdfGenerator.pageCount(5), 1);
    expect(PdfGenerator.pageCount(5, layout: LabelLayout.roll50x25), 5);
    expect(PdfGenerator.pageCount(25, columns: 3, rows: 8), 2);
    for (final layout in LabelLayout.values) {
      for (final type in [
        PdfGenerator.codeTypeQr,
        PdfGenerator.codeTypeBarcode,
      ]) {
        final bytes = await PdfGenerator.generate(
          requests,
          layout: layout,
          codeType: type,
        );
        expect(bytes.length, greaterThan(500));
      }
    }
  });

  testWidgets('QrSheetScreen fits at 360dp and 200% text without errors', (
    tester,
  ) async {
    final products = (await tester.runAsync(() async {
      await db.insertProduct(
        Product(name: 'Parle-G Biscuits 100g', sellingPrice: 10, quantity: 5),
      );
      await db.insertProduct(
        Product(name: 'Tata Salt 1kg', sellingPrice: 28, quantity: 10),
      );
      return db.getAllProducts();
    }))!;

    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(390, 844), 2.0),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: QrSheetScreen(products: products),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Barcode'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Give them short codes'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    }
  });

  testWidgets(
    'QrSheetScreen hides short-code action for staff and tolerates deleted items',
    (tester) async {
      final products = (await tester.runAsync(() async {
        await db.insertProduct(
          Product(name: 'Loose rice', sellingPrice: 50, quantity: 1),
        );
        await db.insertProduct(
          Product(name: 'Loose dal', sellingPrice: 80, quantity: 2),
        );
        return db.getAllProducts();
      }))!;

      // Staff cannot assign short codes.
      db.isAdminMutationAllowed = () => false;
      addTearDown(() => db.isAdminMutationAllowed = null);

      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: QrSheetScreen(products: products),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Barcode'));
      await tester.pump();
      expect(find.text('Give them short codes'), findsNothing);

      // Owner can assign short codes even if one passed product was deleted.
      db.isAdminMutationAllowed = () => true;
      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: QrSheetScreen(products: products),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Barcode'));
      await tester.pump();
      await tester.runAsync(() => db.deleteProduct(products.last.id!));
      await tester.tap(find.text('Give them short codes'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('Give them short codes'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );

  testWidgets(
    'KpiSectionHeader and ItemDetailsScreen fit at 360dp without overflow',
    (tester) async {
      final product = (await tester.runAsync(() async {
        final id = await db.insertProduct(
          Product(
            name: 'Fortune Sunflower Oil 1L',
            sellingPrice: 155,
            purchasePrice: 130,
            quantity: 10,
            gstPercent: 5,
          ),
        );
        return db.getProductById(id);
      }))!;

      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: Column(
              children: [
                KpiSectionHeader(
                  emoji: '📦',
                  title: 'Inventory & Stock Intelligence',
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ItemDetailsScreen(
            product: product,
            categories: const ['Oil'],
            units: const ['pcs', 'ltr'],
            scanBarcode: (_) async => null,
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
    },
  );
}
