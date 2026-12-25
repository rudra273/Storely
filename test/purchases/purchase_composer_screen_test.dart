import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/purchase_bill.dart';
import 'package:storely/models/purchase_composer_draft.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/utils/csv_importer.dart';

import '../support/test_database.dart';

void main() {
  final db = DatabaseHelper.instance;
  late CloudState originalCloud;
  setUpAll(initTestDatabase);
  setUp(() async {
    originalCloud = CloudService.instance.state.value;
    await resetTestDatabase('purchase-composer-ui.db');
  });
  tearDown(() async {
    db.isAdminMutationAllowed = null;
    CloudService.instance.state.value = originalCloud;
    await disposeTestDatabase();
  });
  Future<void> finishSave(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      if (find.text('Saving draft…').evaluate().isEmpty) return;
    }
    fail('Draft save did not finish');
  }

  Future<void> waitForReview(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pumpAndSettle();
      if (find.text('Review purchase file').evaluate().isNotEmpty) return;
    }
    fail('Purchase import review did not open');
  }

  Future<void> chooseExisting(WidgetTester tester, int row, String name) async {
    final field = find.byKey(ValueKey('choice-$row'));
    await Scrollable.ensureVisible(tester.element(field), alignment: 0.25);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Existing: $name').last);
    await tester.pumpAndSettle();
  }

  Widget screen(
    PurchaseComposerDraft draft, {
    List<Product> catalog = const [],
    List<Product>? imported,
    PurchaseDraftLine? newLine,
    Future<PurchaseDraftLine?> Function(PurchaseDraftLine)? editLine,
    Future<int> Function(PurchaseComposerDraft)? commit,
  }) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: NewPurchaseScreen(
      initialDraft: draft,
      catalog: catalog,
      suppliers: const ['Supplier A'],
      addSupplier: (_) async => 'Inline supplier',
      scanBarcode: (_) async => '222',
      addProduct: (_, _, _) async => newLine,
      editProduct: (line, _, _, _) async =>
          editLine == null ? line : await editLine(line),
      pickAndParseImport: (_) async => imported == null
          ? null
          : ImportParseResult(
              imported,
              const [],
              rows: [
                for (var i = 0; i < imported.length; i++)
                  ImportProductRow(i + 2, imported[i]),
              ],
            ),
      commitBatch: commit ?? (_) async => 1,
    ),
  );

  testWidgets(
    'scan chooses stable product and quick restock survives screen restart',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      late PurchaseComposerDraft draft;
      late List<Product> catalog;
      await tester.runAsync(() async {
        await db.insertProduct(
          Product(
            name: 'Tea A',
            barcode: '111',
            quantity: 3,
            sellingPrice: 15,
            purchasePrice: 2,
          ),
        );
        await db.insertProduct(
          Product(
            name: 'Tea B',
            barcode: '222',
            quantity: 5,
            sellingPrice: 25,
            purchasePrice: 3,
          ),
        );
        catalog = await db.getAllProducts();
        draft = await db.openPurchaseDraft();
      });
      await tester.pumpWidget(screen(draft, catalog: catalog));
      await tester.tap(find.byTooltip('Scan an item'));
      await tester.pumpAndSettle();
      expect(find.text('Tea A'), findsNothing);
      await tester.tap(find.text('Tea B'));
      await tester.pumpAndSettle();
      expect(find.textContaining('last cost'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).at(0), '1.25');
      await tester.enterText(find.byType(TextFormField).at(1), '0.00501');
      await tester.ensureVisible(find.text('Add to purchase'));
      await tester.tap(find.text('Add to purchase'));
      await tester.pump();
      expect(
        find.text('Enter a number with up to 4 decimal places'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextFormField).at(1), '0.005');
      await tester.tap(find.text('Add to purchase'));
      await tester.pumpAndSettle();
      await finishSave(tester);
      // The page stays open for the next item, and its row now has a stepper.
      expect(find.text('₹0.01'), findsOneWidget);
      expect(find.byTooltip('One more Tea B'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      late PurchaseComposerDraft recovered;
      await tester.runAsync(() async {
        recovered = await db.openPurchaseDraft();
      });
      expect(recovered.lines.single.restockTarget!.uuid, catalog.last.uuid);
      expect(recovered.lines.single.product.purchasePrice, .005);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(screen(recovered, catalog: catalog));
      expect(find.text('Tea B'), findsOneWidget);
      expect(find.text('Draft saved on this phone'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('optional supplier edits and inline creation are persisted', (
    tester,
  ) async {
    late PurchaseComposerDraft draft;
    await tester.runAsync(() async {
      draft = await db.openPurchaseDraft();
    });
    await tester.pumpWidget(screen(draft));
    await tester.tap(find.text('Choose supplier').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supplier A').last);
    await tester.pumpAndSettle();
    await finishSave(tester);
    await tester.runAsync(() async {
      expect((await db.openPurchaseDraft()).supplier, 'Supplier A');
    });
    await tester.tap(find.text('Supplier A').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('No supplier').last);
    await tester.pumpAndSettle();
    await finishSave(tester);
    await tester.runAsync(() async {
      expect((await db.openPurchaseDraft()).supplier, isNull);
    });
    await tester.tap(find.text('Choose supplier').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add a new supplier').last);
    await tester.pumpAndSettle();
    await finishSave(tester);
    await tester.runAsync(() async {
      expect((await db.openPurchaseDraft()).supplier, 'Inline supplier');
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'import keeps distinct cost lines and preserves product selling price',
    (tester) async {
      late PurchaseComposerDraft draft;
      late Product product;
      await tester.runAsync(() async {
        await db.insertProduct(
          Product(name: 'Tea', quantity: 3, purchasePrice: 2, sellingPrice: 99),
        );
        product = (await db.getAllProducts()).single;
        draft = await db.openPurchaseDraft();
      });
      await tester.pumpWidget(
        screen(
          draft,
          catalog: [product],
          imported: [
            Product(
              name: 'Tea',
              quantity: 2,
              purchasePrice: 4,
              sellingPrice: 1,
              source: ProductSource.imported,
            ),
            Product(
              name: 'Tea',
              quantity: 3,
              purchasePrice: 6,
              sellingPrice: 2,
              source: ProductSource.imported,
            ),
          ],
        ),
      );
      await tester.tap(find.text('Import file'));
      await waitForReview(tester);
      await chooseExisting(tester, 2, 'Tea');
      await chooseExisting(tester, 3, 'Tea');
      await tester.tap(find.text('Add reviewed rows'));
      await tester.pumpAndSettle();
      await finishSave(tester);
      await tester.runAsync(() async {
        final saved = await db.openPurchaseDraft();
        expect(saved.lines.length, 2);
        expect(saved.lines.map((l) => l.product.purchasePrice), [4, 6]);
        expect(saved.lines.map((l) => l.product.sellingPrice), [99, 99]);
        expect(saved.lines.map((l) => l.importRowNumber), [2, 3]);
        expect(saved.lines.every((l) => l.importKey != null), true);
      });
    },
  );

  testWidgets(
    'editing a staged shared new product retains source rows and other lot costs',
    (tester) async {
      late PurchaseComposerDraft draft;
      await tester.runAsync(() async {
        draft = await db.openPurchaseDraft();
      });
      final first = Product(
        name: 'Tea',
        productCode: 'T1',
        quantity: 2,
        purchasePrice: 4,
        purchaseBatchNo: 'A',
        source: ProductSource.imported,
      );
      final second = first.copyWith(
        quantity: 3,
        purchasePrice: 6,
        purchaseBatchNo: 'B',
      );
      await tester.pumpWidget(
        screen(
          draft,
          imported: [first, second],
          editLine: (line) async => PurchaseDraftLine(
            product: line.product.copyWith(
              name: 'Premium Tea',
              purchasePrice: 8,
            ),
            quantityAdded: line.quantityAdded,
          ),
        ),
      );
      await tester.tap(find.text('Import file'));
      await waitForReview(tester);
      await tester.tap(find.text('Add reviewed rows'));
      await tester.pumpAndSettle();
      await finishSave(tester);
      await tester.tap(find.text('Tea').first);
      await tester.pumpAndSettle();
      await finishSave(tester);
      await tester.runAsync(() async {
        final saved = await db.openPurchaseDraft();
        expect(saved.lines.map((l) => l.product.name), [
          'Premium Tea',
          'Premium Tea',
        ]);
        expect(saved.lines.map((l) => l.product.purchasePrice), [8, 6]);
        expect(saved.lines.map((l) => l.product.purchaseBatchNo), ['A', 'B']);
        expect(saved.lines.map((l) => l.importRowNumber), [2, 3]);
        expect(saved.lines.first.importKey, saved.lines.last.importKey);
      });
    },
  );

  testWidgets('incompatible import units reject the entire staged file', (
    tester,
  ) async {
    late PurchaseComposerDraft draft;
    await tester.runAsync(() async {
      draft = await db.openPurchaseDraft();
    });
    await tester.pumpWidget(
      screen(
        draft,
        catalog: [Product(name: 'Rice', uuid: 'rice', quantity: 5, unit: 'kg')],
        imported: [
          Product(name: 'Valid new item', quantity: 1, purchasePrice: 2),
          Product(name: 'Rice', quantity: 1, purchasePrice: 20, unit: 'box'),
        ],
      ),
    );
    await tester.tap(find.text('Import file'));
    await waitForReview(tester);
    await chooseExisting(tester, 3, 'Rice');
    expect(find.textContaining('Convert quantity to kg'), findsOneWidget);
    await tester.runAsync(() async {
      expect((await db.openPurchaseDraft()).lines, isEmpty);
    });
  });

  testWidgets('conflicting import identifiers require file correction', (
    tester,
  ) async {
    late PurchaseComposerDraft draft;
    await tester.runAsync(() async {
      draft = await db.openPurchaseDraft();
    });
    await tester.pumpWidget(
      screen(
        draft,
        catalog: [
          Product(
            name: 'Rice',
            uuid: 'rice',
            productCode: 'RICE',
            barcode: '111',
            quantity: 5,
          ),
        ],
        imported: [
          Product(
            name: 'Rice',
            productCode: 'RICE',
            barcode: '222',
            quantity: 1,
            purchasePrice: 2,
          ),
        ],
      ),
    );
    await tester.tap(find.text('Import file'));
    await waitForReview(tester);
    expect(find.textContaining('Code or barcode differs'), findsOneWidget);
    await tester.runAsync(() async {
      expect((await db.openPurchaseDraft()).lines, isEmpty);
    });
  });

  testWidgets(
    'failed save keeps recent edits visible and blocks purchase confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late PurchaseComposerDraft draft;
      await tester.runAsync(() async {
        draft = await db.openPurchaseDraft();
        await db.savePurchaseDraft(draft.copyWith(supplier: 'Newer editor'));
      });
      var confirmations = 0;
      await tester.pumpWidget(
        screen(
          draft,
          newLine: PurchaseDraftLine(
            product: Product(
              name: 'Unsaved tea',
              quantity: 1,
              purchasePrice: 2,
            ),
            quantityAdded: 1,
          ),
          commit: (_) async {
            confirmations++;
            return 1;
          },
        ),
      );
      await tester.tap(find.text('New item'));
      await tester.pumpAndSettle();
      await finishSave(tester);
      expect(find.text('Unsaved tea'), findsOneWidget);
      expect(find.textContaining('Draft not saved:'), findsOneWidget);
      final save = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Save'),
      );
      expect(save.onPressed, isNull);
      expect(confirmations, 0);
      await tester.runAsync(() async {
        expect((await db.openPurchaseDraft()).supplier, 'Newer editor');
      });
    },
  );

  testWidgets('GST of new and imported items is on the bill, edits included', (
    tester,
  ) async {
    late PurchaseComposerDraft draft;
    await tester.runAsync(() async {
      draft = await db.openPurchaseDraft();
    });
    Product item(String name, double quantity) => Product(
      name: name,
      quantity: quantity,
      purchasePrice: 100,
      gstPercent: 18,
    );
    await tester.pumpWidget(
      screen(
        draft,
        newLine: PurchaseDraftLine(product: item('Oil', 10), quantityAdded: 10),
        imported: [item('Soap', 1)],
        editLine: (line) async => PurchaseDraftLine(
          product: line.product.copyWith(sellingPrice: 150),
          quantityAdded: line.quantityAdded,
        ),
      ),
    );
    Future<PurchaseComposerDraft> saved() async {
      await tester.pumpAndSettle();
      await finishSave(tester);
      return (await tester.runAsync(db.openPurchaseDraft))!;
    }

    await tester.tap(find.text('New item'));
    expect((await saved()).totals.total, BigInt.from(118000));
    await tester.tap(find.text('Oil').first);
    final edited = await saved();
    expect(edited.lines.single.product.sellingPrice, 150);
    expect(edited.totals.total, BigInt.from(118000));
    await tester.tap(find.text('Import file'));
    await waitForReview(tester);
    await tester.tap(find.text('Add reviewed rows'));
    final imported = await saved();
    expect(imported.lines, hasLength(2));
    expect(imported.totals.total, BigInt.from(129800));
  });

  testWidgets(
    'save failure allows deliberate exit and keeps the prior revision',
    (tester) async {
      late PurchaseComposerDraft draft;
      await tester.runAsync(() async {
        draft = await db.openPurchaseDraft();
        await db.savePurchaseDraft(draft.copyWith(supplier: 'Newer editor'));
      });
      final nav = GlobalKey<NavigatorState>();
      final composer =
          (screen(
                    draft,
                    newLine: PurchaseDraftLine(
                      product: Product(
                        name: 'Unsaved',
                        quantity: 1,
                        purchasePrice: 2,
                      ),
                      quantityAdded: 1,
                    ),
                  )
                  as MaterialApp)
              .home!;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          navigatorKey: nav,
          home: const Scaffold(body: Text('Home')),
        ),
      );
      nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => composer));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New item'));
      await tester.pumpAndSettle();
      await finishSave(tester);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Leave without saving recent edits?'), findsOneWidget);
      await tester.tap(find.text('Leave'));
      await tester.pumpAndSettle();
      expect(find.text('Home'), findsOneWidget);
      await tester.runAsync(() async {
        expect((await db.openPurchaseDraft()).supplier, 'Newer editor');
      });
    },
  );

  testWidgets(
    'revoked role immediately hides composer costs and keeps saved data',
    (tester) async {
      late PurchaseComposerDraft draft;
      await tester.runAsync(() async {
        draft = await db.savePurchaseDraft(
          (await db.openPurchaseDraft()).copyWith(
            lines: [
              PurchaseDraftLine(
                product: Product(
                  name: 'Private',
                  quantity: 1,
                  purchasePrice: 8,
                ),
                quantityAdded: 1,
              ),
            ],
          ),
        );
      });
      await tester.pumpWidget(screen(draft));
      expect(find.text('Private'), findsOneWidget);
      db.isAdminMutationAllowed = () => false;
      CloudService.instance.state.value = originalCloud.copyWith(
        message: 'Role changed',
      );
      await tester.pump();
      expect(find.text('Private'), findsNothing);
      expect(find.textContaining('₹'), findsNothing);
      expect(find.textContaining('Your draft is preserved.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('items are added, counted and removed without leaving the list', (
    tester,
  ) async {
    late PurchaseComposerDraft draft;
    late List<Product> catalog;
    await tester.runAsync(() async {
      await db.insertProduct(
        Product(name: 'Soap', quantity: 3, purchasePrice: 16, sellingPrice: 25),
      );
      await db.insertProduct(
        Product(name: 'Brush', quantity: 0, sellingPrice: 30),
      );
      catalog = await db.getAllProducts();
      draft = await db.openPurchaseDraft();
    });
    await tester.pumpWidget(screen(draft, catalog: catalog));
    await tester.tap(find.text('Add items'));
    await tester.pumpAndSettle();
    // Brush was never bought, so its cost is asked for.
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    expect(find.text('Add to purchase'), findsOneWidget);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add').last);
    await tester.pumpAndSettle();
    // Quick taps while a save runs must all be kept.
    await tester.tap(find.byTooltip('One more Soap'));
    await tester.pump();
    await tester.tap(find.byTooltip('One more Soap'));
    await tester.pump();
    await finishSave(tester);
    expect(find.text('₹48.00'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '10');
    await tester.pump();
    expect(find.text('₹160.00'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await finishSave(tester);
    await tester.runAsync(() async {
      final saved = await db.openPurchaseDraft();
      expect(saved.lines.single.quantityAdded, 10);
      expect(saved.lines.single.bill!.quantity, '10');
    });
    await tester.tap(find.byTooltip('Remove Soap'));
    await tester.pump();
    await finishSave(tester);
    expect(find.text('Soap'), findsNothing);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await finishSave(tester);
    expect(find.text('Soap'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('payment, due date and a percentage discount are on the page', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late PurchaseComposerDraft draft;
    await tester.runAsync(() async {
      draft = await db.savePurchaseDraft(
        (await db.openPurchaseDraft()).copyWith(
          supplier: 'Supplier A',
          date: DateTime(2026, 5, 10),
          lines: [
            PurchaseDraftLine(
              product: Product(name: 'Soap', quantity: 10, purchasePrice: 20),
              quantityAdded: 10,
            ),
          ],
        ),
      );
    });
    PurchaseComposerDraft? committed;
    await tester.pumpWidget(
      screen(
        draft,
        commit: (value) async {
          committed = value;
          return 1;
        },
      ),
    );
    await tester.tap(find.text('Discount'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Percent (%)'));
    await tester.pump();
    await tester.enterText(find.byType(TextFormField), '5');
    await tester.pump();
    expect(find.text('₹10.00 off ₹200.00'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await finishSave(tester);
    await tester.tap(find.text('Part of it'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(find.text('Enter the amount paid now'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), '100');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await finishSave(tester);
    await tester.tap(find.text('15 days'));
    await tester.pump();
    await finishSave(tester);
    expect(find.text('You will owe ₹90.00'), findsOneWidget);
    // Printed 40 paise lower: one tap puts it in round-off.
    await tester.tap(find.text('Check against the printed total'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '189.60');
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await finishSave(tester);
    await tester.tap(find.text('Put -₹0.40 in round-off'));
    await tester.pump();
    await finishSave(tester);
    expect(find.text('Matches the printed total'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump();
    expect(committed!.details.discount, '10.00');
    expect(committed!.details.paidNow, '100');
    expect(committed!.details.dueDate, DateTime(2026, 5, 25));
    expect(committed!.totals.total, BigInt.from(18960));
    expect(tester.takeException(), isNull);
  });

  testWidgets('the purchase pages fit a small phone at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    late PurchaseComposerDraft draft;
    late List<Product> catalog;
    await tester.runAsync(() async {
      await db.insertProduct(
        Product(
          name: 'Tea with a long name for a small screen',
          quantity: 3,
          purchasePrice: 1600,
        ),
      );
      catalog = await db.getAllProducts();
      draft = await db.savePurchaseDraft(
        (await db.openPurchaseDraft()).copyWith(
          supplier: 'Supplier A',
          details: PurchaseBillDetails(
            invoiceNumber: 'INV/2026/000123',
            payment: PurchaseBillDetails.partial,
            paidNow: '100',
            printedTotal: '1599.50',
            dueDate: DateTime(2030),
          ),
          lines: [
            PurchaseDraftLine(
              product: catalog.single.copyWith(quantity: 1),
              quantityAdded: 1,
              restockTarget: catalog.single,
            ),
          ],
        ),
      );
    });
    await tester.pumpWidget(screen(draft, catalog: catalog));
    expect(tester.takeException(), isNull);
    // The bottom bar leaves most of the screen to the bill.
    expect(
      tester.getSize(find.byType(CustomScrollView)).height,
      greaterThan(300),
    );
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(CustomScrollView), const Offset(0, -300));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 5000));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Add items'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add items'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Supplier A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Supplier A'));
    await tester.pumpAndSettle();
    expect(find.text('Who is this bill from?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
