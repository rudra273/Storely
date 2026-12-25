import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/purchase_bill.dart';
import 'package:storely/models/purchase_composer_draft.dart';
import 'package:storely/models/purchase_document.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';

void main() {
  final db = DatabaseHelper.instance;

  group('line amounts', () {
    PurchaseLineAmounts of(PurchaseLineBill bill, {bool withTax = false}) =>
        bill.amounts(costIncludesTax: withTax);

    test('a cost before GST and with GST give the same item cost', () {
      final before = of(
        const PurchaseLineBill(quantity: '10', rate: '100', gstPercent: '18'),
      );
      final after = of(
        const PurchaseLineBill(
          quantity: '10',
          rate: '118',
          gstPercent: '18',
          rateIncludesTax: true,
        ),
      );
      for (final line in [before, after]) {
        expect(line.unitCost, '100');
        expect(purchaseCentsText(line.tax), '180.00');
      }
      const typed = PurchaseLineBill(
        quantity: '10',
        rate: '100',
        gstPercent: '18',
      );
      expect(of(typed, withTax: true).unitCost, '118');
    });

    test('boxes, free goods and a line discount set stock and cost', () {
      final line = of(
        const PurchaseLineBill(
          quantity: '10',
          freeQuantity: '1',
          packSize: '12',
          packName: 'Box',
          rate: '240',
          discount: '24',
        ),
      );
      expect(line.stockQuantity, '132');
      expect(line.freeStock, '12');
      expect(line.unitCost, '18'); // 2376 / 132
    });

    test('a plain cost stays as typed, below a paisa too', () {
      final line = of(const PurchaseLineBill(quantity: '1.25', rate: '0.005'));
      expect(line.unitCost, '0.005');
    });

    test('refuses a discount above the line and a zero quantity', () {
      expect(
        () => of(
          const PurchaseLineBill(quantity: '1', rate: '10', discount: '11'),
        ),
        throwsFormatException,
      );
      expect(
        () => of(const PurchaseLineBill(quantity: '0', rate: '10')),
        throwsFormatException,
      );
    });

    test('converts a suggested cost', () {
      expect(convertRate('100', '18', addTax: true), '118');
      expect(convertRate('118', '18', addTax: false), '100');
      expect(packRate('2.5', '12'), '30');
    });
  });

  group('saved bills', () {
    setUpAll(initTestDatabase);
    setUp(() => resetTestDatabase('purchase-bill-test.db'));
    tearDown(disposeTestDatabase);

    PurchaseDraftLine line(PurchaseLineBill bill, {Product? restock}) {
      final product =
          restock ?? Product(name: 'Tea', sellingPrice: 20, quantity: 0);
      final amounts = bill.amounts(costIncludesTax: costIncludesTax(product));
      final quantity = double.parse(amounts.stockQuantity);
      return PurchaseDraftLine(
        product: product.copyWith(
          quantity: quantity,
          purchasePrice: double.parse(amounts.unitCost),
        ),
        quantityAdded: quantity,
        restockTarget: restock,
        bill: bill,
      );
    }

    const three = PurchaseLineBill(
      quantity: '3',
      freeQuantity: '4',
      rate: '33.33',
      gstPercent: '5',
      supplierItemName: 'TEA 100G',
    );

    Future<PurchaseComposerDraft> save(
      PurchaseBillDetails details, {
      String? supplier = 'Acme',
      DateTime? date,
      PurchaseLineBill bill = three,
      Product? restock,
    }) async {
      await db.addSupplier('Acme');
      return db.savePurchaseDraft(
        (await db.openPurchaseDraft(another: true)).copyWith(
          supplier: supplier,
          date: date ?? DateTime(2026, 5, 10),
          lines: [line(bill, restock: restock)],
          details: details,
        ),
      );
    }

    Future<int> confirm(PurchaseComposerDraft draft) =>
        db.commitProductPurchaseBatch(
          [],
          purchaseDate: draft.date,
          composerDraft: draft,
        );

    test('the whole bill is kept and its total is exact', () async {
      // 99.99 + 5.00 GST + 10 freight - 5 discount + 0.01 round-off
      final draft = await save(
        PurchaseBillDetails(
          invoiceNumber: 'A-1',
          notes: 'Two cartons',
          charges: '10',
          discount: '5',
          roundOff: '0.01',
          printedTotal: '110.00',
          payment: PurchaseBillDetails.partial,
          paidNow: '60',
          paymentMethod: 'upi',
          dueDate: DateTime(2026, 6, 10),
        ),
      );
      expect(draft.problem, isNull);
      await confirm(draft);

      final json = (await db.getPurchaseDocuments()).single.toJson();
      expect(json['invoice_number'], 'A-1');
      expect(json['tax_amount'], '5.00');
      expect(json['total'], '110.00');
      expect(json['payment_status'], 'partial');
      expect(json['paid_now'], '60.00');
      expect(json['balance_due'], '50.00');
      expect(json['due_date'], '2026-06-10');
      expect(json['payment_method'], 'upi');
      final item = (json['items'] as List).single as Map;
      expect(item['free_quantity'], '4');
      expect(item['line_tax'], '5.00');
      expect(
        (await db.getPurchaseDocuments()).single.lineItems.single.billedLabel,
        'Billed at ₹33.33 · before 5% GST · 4 free',
      );
      // Seven at 14.2843 make 99.99; the parts always add up to the total.
      final parts =
          purchasePaise(json['subtotal'] as String) +
          purchasePaise(json['tax_amount'] as String) +
          purchasePaise(json['charges_amount'] as String) -
          purchasePaise(json['discount_amount'] as String) +
          purchasePaise(json['round_off'] as String);
      expect(parts, purchasePaise('110.00'));
    });

    test('a printed total that differs blocks saving', () async {
      final draft = await save(const PurchaseBillDetails(printedTotal: '200'));
      expect(draft.problem, contains('The bill says'));
      await expectLater(confirm(draft), throwsStateError);
      expect(await db.getAllProducts(), isEmpty);
    });

    test('payment needs a supplier and is never assumed', () async {
      final plain = await save(const PurchaseBillDetails(), supplier: null);
      expect(plain.problem, isNull);
      final credit = plain.copyWith(
        details: const PurchaseBillDetails(payment: PurchaseBillDetails.unpaid),
      );
      expect(credit.problem, contains('Choose a supplier'));
      await confirm(plain);
      final json = (await db.getPurchaseDocuments()).single.toJson();
      expect(json['payment_status'], 'not_recorded');
      expect(json.containsKey('paid_now'), isFalse);
    });

    test('one bill number per supplier in a financial year', () async {
      const first = PurchaseBillDetails(invoiceNumber: 'A-1');
      await confirm(await save(first, date: DateTime(2025, 4, 1)));
      final tea = (await db.getAllProducts()).single;
      final again = await save(
        const PurchaseBillDetails(invoiceNumber: ' a-1 '),
        date: DateTime(2026, 3, 31),
        restock: tea,
      );
      await expectLater(confirm(again), throwsStateError);
      expect((await db.getAllProducts()).single.quantity, tea.quantity);
      // A new financial year starts the numbers again.
      final nextYear = await db.savePurchaseDraft(
        again.copyWith(date: DateTime(2026, 4, 1)),
      );
      await confirm(nextYear);
      expect(await db.getPurchaseDocuments(), hasLength(2));
    });

    test('new prices apply, and names and packs are remembered', () async {
      await db.insertProduct(
        Product(name: 'Tea', sellingPrice: 20, printedMrp: 22, quantity: 0),
      );
      final tea = (await db.getAllProducts()).single;
      await confirm(
        await save(
          const PurchaseBillDetails(),
          restock: tea,
          bill: const PurchaseLineBill(
            quantity: '2',
            rate: '120',
            packName: 'Box',
            packSize: '10',
            supplierItemName: 'TEA 100G',
            newSellingPrice: '18.50',
          ),
        ),
      );
      final after = (await db.getAllProducts()).single;
      expect(after.quantity, 20);
      expect(after.sellingPrice, 18.5);
      expect(after.printedMrp, 22);
      final memory = await db.getPurchaseMemory();
      expect(memory.itemFor('acme', 'Tea 100g'), tea.uuid);
      expect(memory.itemFor('Someone else', 'Tea 100g'), isNull);
      expect(memory.packs[tea.uuid], (name: 'Box', size: '10'));
    });

    test('several unfinished purchases are kept apart', () async {
      final first = await save(const PurchaseBillDetails(invoiceNumber: '1'));
      final second = await save(const PurchaseBillDetails(invoiceNumber: '2'));
      expect(second.uuid, isNot(first.uuid));
      expect((await db.getPurchaseDrafts()).map((d) => d.uuid).toSet(), {
        first.uuid,
        second.uuid,
      });
      await confirm(first);
      expect((await db.getPurchaseDrafts()).single.toJson(), second.toJson());
    });

    test('version 32 upgrade keeps the draft and allows another', () async {
      final sql = await db.database;
      final draft = await save(const PurchaseBillDetails());
      await sql.execute('DROP INDEX idx_purchase_drafts_editing');
      await sql.execute(
        "CREATE UNIQUE INDEX idx_purchase_draft_active ON purchase_drafts(shop_id) WHERE status = 'editing'",
      );
      await sql.execute('PRAGMA user_version = 32');
      await db.close();
      expect((await db.openPurchaseDraft()).toJson(), draft.toJson());
      final another = await db.openPurchaseDraft(another: true);
      expect(another.uuid, isNot(draft.uuid));
    });
  });

  group('sheets at 200% text on a small phone', () {
    Future<void> pump(WidgetTester tester, Widget sheet) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: Scaffold(body: sheet),
          ),
        ),
      );
    }

    testWidgets('a discount can be a percentage', (tester) async {
      await pump(
        tester,
        PurchaseFieldSheet(
          title: 'Discount on the whole bill',
          label: 'Discount (₹)',
          percentOf: BigInt.from(20000),
        ),
      );
      await tester.tap(find.text('Percent (%)'));
      await tester.pump();
      await tester.enterText(find.byType(TextFormField), '2.5');
      await tester.pump();
      expect(find.text('₹5.00 off ₹200.00'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField), '101');
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pump();
      expect(find.text('Enter 100 or less'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('item with GST and a box', (tester) async {
      await pump(
        tester,
        PurchaseRestockSheet(
          gstRegistered: false,
          lastPack: (name: 'Box', size: '12'),
          product: Product(
            name: 'Tea with a long name for a small screen',
            purchasePrice: 100,
            sellingPrice: 130,
            gstPercent: 18,
            quantity: 0,
          ),
        ),
      );
      // Last cost was before GST; an unregistered shop sees it with GST.
      expect(find.text('118'), findsOneWidget);
      await tester.ensureVisible(find.text('Box, free items and discount'));
      await tester.tap(find.text('Box, free items and discount'));
      await tester.pumpAndSettle();
      final pack = find.textContaining('Bought last time in Box of 12');
      await tester.ensureVisible(pack);
      await tester.tap(pack);
      await tester.pumpAndSettle();
      expect(find.text('1416'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an item never bought before has no cost yet', (tester) async {
      await pump(
        tester,
        PurchaseRestockSheet(
          gstRegistered: false,
          lastPack: (name: 'Box', size: '12'),
          product: Product(name: 'Soap', sellingPrice: 25, quantity: 0),
        ),
      );
      expect(find.text('0'), findsNothing);
      await tester.ensureVisible(find.text('Box, free items and discount'));
      await tester.tap(find.text('Box, free items and discount'));
      await tester.pumpAndSettle();
      final pack = find.textContaining('Bought last time in Box of 12');
      await tester.ensureVisible(pack);
      await tester.tap(pack);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // An unregistered shop types costs with GST in them.
      final gst = find.widgetWithText(
        TextFormField,
        'GST % on this item (optional)',
      );
      await tester.ensureVisible(gst);
      await tester.enterText(gst, '18');
      await tester.pumpAndSettle();
      final chip = tester.widget<AppFilterChip>(
        find.widgetWithText(AppFilterChip, 'With GST'),
      );
      expect(chip.selected, isTrue);
    });

    test('a percentage discount follows the quantity', () {
      const bill = PurchaseLineBill(
        quantity: '1',
        rate: '100',
        discount: '10.00',
        discountPercent: '10',
      );
      final more = PurchaseLineBill.fromJson(bill.withQuantity('3').toJson());
      expect(more.discount, '30.00');
      expect(more.amounts(costIncludesTax: false).taxable, BigInt.from(27000));
      expect(
        more.documentFields(costIncludesTax: false).keys,
        isNot(contains('discount_percent')),
      );
    });

    test('free goods are counted in the item unit', () {
      const bill = PurchaseLineBill(
        quantity: '2',
        freeQuantity: '1',
        packSize: '12',
        rate: '120',
      );
      expect(bill.freeStock, '12');
    });
  });
}
