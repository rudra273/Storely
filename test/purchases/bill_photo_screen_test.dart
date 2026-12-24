import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/purchase_composer_draft.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/utils/csv_importer.dart';

import '../support/ai_contract.dart';
import '../support/fake_stocker.dart';
import '../support/test_database.dart';

Json _reply(String id, {void Function(Json bill, List<Json> lines)? change}) {
  final json = stockerReply('bill', id);
  change?.call(json['bill'] as Json, (json['lines'] as List).cast<Json>());
  return json;
}

void main() {
  final db = DatabaseHelper.instance;
  setUpAll(initTestDatabase);
  setUp(() => resetTestDatabase('bill-photo-ui.db'));
  tearDown(disposeTestDatabase);

  late FakeStocker photos;
  late PurchaseComposerDraft draft;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> open(
    WidgetTester tester, {
    List<Product> items = const [],
    Size size = const Size(390, 844),
    double text = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    photos = FakeStocker();
    late List<Product> catalog;
    await tester.runAsync(() async {
      for (final item in items) {
        await db.insertProduct(item);
      }
      catalog = await db.getAllProducts();
      draft = await db.openPurchaseDraft();
    });
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: NewPurchaseScreen(
          initialDraft: draft,
          catalog: catalog,
          suppliers: const ['Sharma Traders'],
          addSupplier: (typed) async => typed,
          scanBarcode: (_) async => null,
          addProduct: (_, _, _) async => null,
          editProduct: (line, _, _, _) async => line,
          pickAndParseImport: (_) async => null,
          commitBatch: (_) async => 1,
          stocker: (_) => photos,
          importWithAi: (_, stocker) async {
            expect(stocker, photos);
            final soap = Product(
              name: 'Soap',
              quantity: 5,
              sellingPrice: 30,
              purchasePrice: 20,
            );
            return ImportParseResult(
              [soap],
              const [],
              rows: [ImportProductRow(2, soap)],
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await settle(tester);
  }

  Future<void> readBill(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Add using AI'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.text('Add using AI'));
    expect(find.text('Storely Stocker'), findsOneWidget);
    expect(find.text('2 reads left today'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('stocker-camera')));
    await tap(tester, find.text('Read bill'));
  }

  Finder field(int row, String label) => find.descendant(
    of: find.byKey(ValueKey('bill-photo-$row')),
    matching: find.widgetWithText(TextField, label),
  );

  testWidgets('a photo fills the purchase and it can be saved', (tester) async {
    await open(
      tester,
      items: [
        Product(
          name: 'Tata Salt 1kg',
          unit: 'pcs',
          quantity: 5,
          sellingPrice: 28,
          purchasePrice: 17,
        ),
      ],
    );
    photos.answers.add(_reply('wholesale-gst-bill'));
    await readBill(tester);

    // The saved item and supplier are found; the box size and the new item's
    // price are the owner's to confirm.
    expect(find.text('Your item: Tata Salt 1kg'), findsOneWidget);
    expect(
      tester.widget<TextField>(field(0, 'pcs in one Box')).controller!.text,
      '25',
    );
    await tester.scrollUntilVisible(
      field(1, 'Selling price (₹)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(field(1, 'Selling price (₹)'), '');
    await tester.pumpAndSettle();
    expect(find.text('1 still to answer'), findsOneWidget);
    await tester.enterText(field(1, 'Selling price (₹)'), '44');
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('bill-photo-done')));

    expect(find.text('Sharma Traders'), findsOneWidget);
    expect(find.text('ST/1042'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Matches the printed total'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.runAsync(() async {
      final saved = await db.openPurchaseDraft();
      expect(saved.problem, isNull);
      expect(saved.date, DateTime(2026, 12, 21));
      await db.commitProductPurchaseBatch(
        const [],
        purchaseDate: saved.date,
        composerDraft: saved,
      );
      final items = {for (final p in await db.getAllProducts()) p.name: p};
      expect(items['Tata Salt 1kg']!.quantity, 55);
      expect(items['Tata Salt 1kg']!.sellingPrice, 28);
      expect(items['Dettol Soap 75g']!.quantity, 13);
      expect(items['Dettol Soap 75g']!.sellingPrice, 44);
      expect(items['Dettol Soap 75g']!.gstPercent, 18);
      final again = await db.findRecordedPurchase(
        supplier: 'sharma traders',
        invoiceNumber: null,
        date: saved.date,
        total: '1379.00',
      );
      expect(again?.invoiceNumber, 'ST/1042');
      expect(
        await db.findRecordedPurchase(
          supplier: 'Sharma Traders',
          invoiceNumber: null,
          date: saved.date,
          total: '1378.00',
        ),
        isNull,
      );
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('each doubtful detail is cleared only by looking at it', (
    tester,
  ) async {
    await open(tester);
    photos.answers.add(
      _reply(
        'text-on-the-bill-is-data',
        change: (bill, lines) {
          bill['supplier_name'] = 'New Agency';
          bill['unclear'] = ['bill_number', 'bill_date'];
          lines.single['quantity'] = null;
          lines.single['unclear'] = ['quantity'];
        },
      ),
    );
    await readBill(tester);
    await tester.enterText(field(0, 'Selling price (₹)'), '8');
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('bill-photo-done')));
    // The supplier was not settled, so it is asked about and not created.
    Future<List<String>> marks() async => (await tester.runAsync(
      () async => (await db.openPurchaseDraft()).details.unclear,
    ))!;
    expect(await marks(), ['invoice_number', 'date', 'supplier']);
    expect(find.text('Choose supplier'), findsOneWidget);
    expect(find.text('Check Pen: quantity.'), findsOneWidget);

    await tap(tester, find.text('Add number'));
    await tap(tester, find.text('Done'));
    expect(await marks(), ['date', 'supplier']);
    await tap(tester, find.text('Choose supplier'));
    await tap(tester, find.text('Sharma Traders'));
    expect(await marks(), ['date']);

    // The line opens on its empty quantity, not on the item form.
    await tap(tester, find.text('Pen'));
    expect(find.textContaining('Check against the bill: quantity'), findsOne);
    await tester.enterText(find.byType(TextFormField).first, '10');
    await tap(tester, find.widgetWithText(FilledButton, 'Update line'));
    await tester.runAsync(() async {
      final saved = await db.openPurchaseDraft();
      expect(saved.lines.single.quantityAdded, 10);
      expect(saved.lines.single.product.purchasePrice, 5);
      expect(saved.problem, 'Check these bill details: bill date.');
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('a failure or another picture adds nothing and keeps the photo', (
    tester,
  ) async {
    await open(tester);
    photos.answers.addAll([
      TimeoutException('slow'),
      {'v': 3, 'job': 'bill', 'status': 'not_a_bill', 'reads_left': 1},
      _reply('text-on-the-bill-is-data'),
    ]);
    await readBill(tester);
    expect(find.textContaining('Check your internet'), findsOneWidget);
    await tap(tester, find.text('Read bill'));
    expect(find.textContaining('does not look like a supplier bill'), findsOne);
    await tap(tester, find.text('Read bill'));
    // The same photos keep their key, so a lost answer is not counted twice.
    expect({for (final r in photos.requests) r['request_key']}, hasLength(1));

    // Going back asks first, and adds nothing.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Leave'));
    expect(find.text('Choose supplier'), findsOneWidget);
    await tester.runAsync(() async {
      expect((await db.openPurchaseDraft()).lines, isEmpty);
    });
  });

  testWidgets('two lines of one new item make one item', (tester) async {
    await open(tester);
    photos.answers.add(
      _reply(
        'text-on-the-bill-is-data',
        change: (bill, lines) {
          bill['supplier_name'] = null;
          bill['printed_total'] = '110.00';
          lines.add({...lines.single, 'rate': '6', 'amount': '60'});
        },
      ),
    );
    await readBill(tester);
    await tester.enterText(field(0, 'Selling price (₹)'), '8');
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('bill-photo-done')));
    await tester.runAsync(() async {
      final saved = await db.openPurchaseDraft();
      expect(saved.problem, isNull);
      await db.commitProductPurchaseBatch(
        const [],
        purchaseDate: saved.date,
        composerDraft: saved,
      );
      expect((await db.getAllProducts()).single.quantity, 20);
    });
  });

  testWidgets('a supplier file is chosen in the same place', (tester) async {
    await open(tester);
    await tester.scrollUntilVisible(
      find.text('Add using AI'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.text('Add using AI'));
    await tap(tester, find.byKey(const ValueKey('stocker-file')));
    expect(find.text('Review purchase file'), findsOneWidget);
    await tap(tester, find.text('Add reviewed rows'));
    expect(find.text('Soap'), findsOneWidget);
    expect(photos.requests, isEmpty);
  });

  testWidgets('the same photos on a second purchase are pointed out', (
    tester,
  ) async {
    await open(tester);
    Json reply() => _reply(
      'text-on-the-bill-is-data',
      change: (bill, _) => bill
        ..['supplier_name'] = null
        ..['bill_number'] = null,
    );
    photos.answers.addAll([reply(), reply()]);
    for (var i = 0; i < 2; i++) {
      await readBill(tester);
      await tester.enterText(field(0, 'Selling price (₹)'), '8');
      await tester.pumpAndSettle();
      await tap(tester, find.byKey(const ValueKey('bill-photo-done')));
    }
    expect(find.textContaining('added to a purchase before'), findsOneWidget);
    await tap(tester, find.text('Do not add'));
    await tester.runAsync(() async {
      final saved = await db.openPurchaseDraft();
      expect(saved.lines, hasLength(1));
      expect(saved.details.fileKeys, hasLength(1));
      await db.commitProductPurchaseBatch(
        const [],
        purchaseDate: saved.date,
        composerDraft: saved,
      );
      expect(
        await db.hasPurchaseImportFingerprint(
          '',
          fileKey: saved.details.fileKeys.single,
        ),
        isTrue,
      );
    });
  });

  testWidgets('both pages fit a small phone at 200% text', (tester) async {
    await open(
      tester,
      size: const Size(360, 640),
      text: 2,
      items: [
        for (final n in ['Tata Salt', 'Tata Salt Lite'])
          Product(name: n, unit: 'pcs', quantity: 5, sellingPrice: 28),
      ],
    );
    photos.answers.add(_reply('wholesale-gst-bill'));
    await readBill(tester);
    expect(find.text('Check the items'), findsOneWidget);
    final list = find.byType(Scrollable).first;
    for (var i = 0; i < 12; i++) {
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });
}
