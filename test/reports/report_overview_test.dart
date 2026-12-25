import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_totals.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/pricing.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/product_purchase.dart';
import 'package:storely/models/purchase_bill.dart';
import 'package:storely/models/purchase_composer_draft.dart';
import 'package:storely/models/report_period.dart';

import '../support/test_database.dart';

void main() {
  final db = DatabaseHelper.instance;
  final now = DateTime.now();
  DateTime daysAgo(int days, [int hour = 10]) =>
      DateTime(now.year, now.month, now.day - days, hour);

  setUpAll(initTestDatabase);

  setUp(() async {
    await resetTestDatabase();
    // Registered shop, 5% GST: 157.50 each is 150 + GST, bought at 100.
    await db.saveGlobalPricingSettings(
      const GlobalPricingSettings(gstRegistered: true),
    );
  });

  tearDown(() async {
    db.isAdminMutationAllowed = null;
    await resetTestDatabase();
  });

  Future<int> product({String name = 'Rice', double cost = 100}) =>
      db.insertProduct(
        Product(
          name: name,
          sellingPrice: 157.5,
          purchasePrice: cost,
          gstPercent: 5,
          quantity: 100,
        ),
      );

  Future<Bill> sell(
    int productId, {
    double qty = 1,
    double? paid,
    String method = 'cash',
    DateTime? at,
    String name = 'Asha',
    String? phone = '9876543210',
  }) async {
    final cart = await db.buildBillItemForProduct(
      (await db.getProductById(productId))!,
    );
    cart.quantity = qty;
    final item = BillTotals.taxedItem(
      cart,
      discountPercent: 0,
      gstRegistered: true,
      interState: false,
    );
    final t = BillTotals.fromTaxedItems([item]);
    final id = await db.insertBill(
      Bill(
        customerName: name,
        customerPhone: phone,
        subtotalAmount: t.subtotal,
        taxableAmount: t.taxableAmount,
        cgstAmount: t.cgstAmount,
        sgstAmount: t.sgstAmount,
        totalAmount: t.grandTotal,
        itemCount: 1,
        isPaid: (paid ?? t.grandTotal) >= t.grandTotal,
        paidAmount: paid ?? t.grandTotal,
        paymentMethod: method,
        createdAt: at ?? daysAgo(0),
      ),
      [item],
    );
    return (await db.getBillById(id))!;
  }

  Future<void> giveBack(Bill bill, double qty, {bool adjust = false}) =>
      db.createCreditNote(
        billId: bill.id!,
        quantities: {bill.items.single.uuid: qty},
        settlement: adjust
            ? DatabaseBills.creditNoteSettleAdjust
            : DatabaseBills.creditNoteSettleRefund,
        createdAt: daysAgo(0, 12),
      );

  group('periods', () {
    test('today, week and month match Home and end today', () {
      final at = DateTime(2026, 3, 31, 15);
      final today = ReportPeriod.today(at);
      expect((today.from, today.to), ('2026-03-31', '2026-03-31'));
      expect(today.previousTo, '2026-03-30');
      expect(today.barUnit, SalesBarUnit.hour);

      final week = ReportPeriod.week(at);
      expect((week.from, week.to), ('2026-03-25', '2026-03-31'));
      expect(
        (week.previousFrom, week.previousTo),
        ('2026-03-18', '2026-03-24'),
      );

      final month = ReportPeriod.month(at);
      expect((month.from, month.to), ('2026-03-01', '2026-03-31'));
      expect(
        (month.previousFrom, month.previousTo),
        ('2026-02-01', '2026-02-28'),
      );
    });

    test('a custom range compares to the same number of days before', () {
      final range = ReportPeriod.custom(
        DateTime(2026, 3, 10, 18),
        DateTime(2026, 3, 1),
      );
      expect((range.from, range.to), ('2026-03-01', '2026-03-10'));
      expect(range.days, 10);
      expect(
        (range.previousFrom, range.previousTo),
        ('2026-02-19', '2026-02-28'),
      );
      expect(
        ReportPeriod.custom(DateTime(2026, 1), DateTime(2026, 3, 1)).barUnit,
        SalesBarUnit.week,
      );
      expect(
        ReportPeriod.custom(DateTime(2025, 4), DateTime(2026, 3, 31)).barUnit,
        SalesBarUnit.month,
      );
    });

    test('change needs something to compare to', () {
      expect(changePercent(150, 100), 50);
      expect(changePercent(50, 100), -50);
      expect(changePercent(50, 0), isNull);
      expect(changePercent(50, -10), isNull);
    });
  });

  test('sales card: part payments, old dues, returns, cancelled', () async {
    final id = await product();
    final old = await sell(id, qty: 2, paid: 0, at: daysAgo(10)); // 315 owed
    await sell(id, qty: 2, paid: 100, method: 'upi'); // 315, 215 to come
    final returned = await sell(id, qty: 2); // 315 cash
    await giveBack(returned, 1); // 157.50 back in cash
    await db.cancelBill((await sell(id, qty: 5)).id!, reason: 'test');
    await db.recordBillPayment(old.id!, amount: 50, paymentMethod: 'bank');

    final o = await db.reportOverview(ReportPeriod.today(), includeCosts: true);
    expect(o.current.sales, 472.5);
    expect(o.current.stillToCome, 215);
    expect(o.current.receivedOnSales, 257.5);
    // Also the 50 for the old bill.
    expect(o.current.received, 307.5);
    expect(o.current.receivedByMethod, {
      'cash': 157.5,
      'upi': 100.0,
      'bank': 50.0,
    });
    expect(o.current.billCount, 2);
    expect(o.current.averageBill, 236.25);
    expect((o.returns, o.returnCount), (157.5, 1));
    expect(o.previous.sales, 0);
    expect(o.toCollect, 480);
    expect(o.customersToCollect, 1);
    expect(o.overdue, 0);
    // 3 kept units at 150 - 100.
    expect(o.profit!.grossProfit, 150);
  });

  test('a return adjusted against the bill moves no money', () async {
    final id = await product();
    final bill = await sell(id, qty: 2, paid: 0);
    await giveBack(bill, 1, adjust: true);

    final o = await db.reportOverview(ReportPeriod.today(), includeCosts: true);
    expect(o.current.sales, 157.5);
    expect(o.current.received, 0);
    expect(o.current.receivedByMethod, isEmpty);
    expect(o.current.stillToCome, 157.5);
    expect(o.toCollect, 157.5);
  });

  test('previous period, overdue and bars', () async {
    final id = await product();
    await sell(id, qty: 2, at: daysAgo(0, 9));
    await sell(id, at: daysAgo(6));
    await sell(id, at: daysAgo(7)); // the week before
    await sell(id, paid: 0, at: daysAgo(40));

    final week = await db.reportOverview(
      ReportPeriod.week(),
      includeCosts: true,
    );
    expect(week.current.sales, 472.5);
    expect(week.previous.sales, 157.5);
    expect(changePercent(week.current.sales, week.previous.sales), 200);
    expect(week.previousProfit!.grossProfit, 50);
    expect(week.overdue, 157.5);
    expect(week.bars, hasLength(7));
    expect(week.bars.first.sales, 157.5);
    expect(week.bars[1].sales, 0);
    expect(week.bars.last.sales, 315);

    final today = await db.reportOverview(
      ReportPeriod.today(),
      includeCosts: true,
    );
    expect(today.bars, hasLength(24));
    expect(today.bars[9].sales, 315);

    for (final days in [45, 200]) {
      final range = await db.reportOverview(
        ReportPeriod.custom(daysAgo(days - 1), daysAgo(0)),
        includeCosts: false,
      );
      expect(range.current.sales, 787.5);
      expect(range.bars.fold(0.0, (s, b) => s + b.sales), 787.5);
      expect(range.bars.last.end, DateTime(now.year, now.month, now.day + 1));
    }
  });

  test('staff get no costs', () async {
    await product();
    db.isAdminMutationAllowed = () => false;
    final o = await db.reportOverview(
      ReportPeriod.today(),
      includeCosts: false,
    );
    expect([
      o.profit,
      o.previousProfit,
      o.purchases,
      o.toPay,
      o.stockValue,
    ], everyElement(isNull));
    await expectLater(db.supplierDues(), throwsStateError);
  });

  test('stock, purchases, expenses and supplier dues', () async {
    final id = await product(); // 100 opening stock at 100
    await db.insertProduct(
      Product(name: 'Salt', sellingPrice: 20, purchasePrice: 10, quantity: 0),
    );
    await db.restockProduct(
      (await db.getProductById(id))!,
      quantityAdded: 5,
      purchaseDate: DateTime.now(),
    );
    await db.saveExpense(
      Expense(date: DateTime.now(), amount: 30, category: 'Tea'),
    );
    await db.saveParty(
      Party(type: PartyType.supplier, name: 'Mill', openingBalance: -500),
    );
    // Paid in advance: not a due.
    await db.saveParty(
      Party(type: PartyType.supplier, name: 'Farm', openingBalance: 200),
    );
    await db.addSupplier('Acme');
    await db.commitProductPurchaseBatch(
      [],
      purchaseDate: daysAgo(3),
      composerDraft: await db.savePurchaseDraft(
        (await db.openPurchaseDraft(another: true)).copyWith(
          supplier: 'Acme',
          date: daysAgo(3),
          lines: [
            PurchaseDraftLine(
              product: Product(
                name: 'Tea',
                sellingPrice: 20,
                purchasePrice: 10,
                quantity: 80,
              ),
              quantityAdded: 80,
              bill: const PurchaseLineBill(quantity: '80', rate: '10'),
            ),
          ],
          details: const PurchaseBillDetails(
            payment: PurchaseBillDetails.partial,
            paidNow: '100',
          ),
        ),
      ),
    );

    // Bought without saying whether it was paid.
    await db.commitProductPurchaseBatch([
      ProductPurchaseCommit(
        product: Product(name: 'Soap', purchasePrice: 10, quantity: 10),
        quantityAdded: 10,
      ),
    ], purchaseDate: daysAgo(3));

    final o = await db.reportOverview(ReportPeriod.today(), includeCosts: true);
    expect((o.lowStockCount, o.outOfStockCount), (1, 1));
    // Restocked straight on the item: not a purchase.
    expect((o.purchases, o.stockAdded), (0, 500));
    final week = await db.reportOverview(
      ReportPeriod.custom(daysAgo(3), daysAgo(0)),
      includeCosts: true,
    );
    // Tea from Acme and the soap.
    expect((week.purchases, week.stockAdded), (900, 500));
    expect(o.profit!.expenses, 30);
    expect(o.stockValue, 105 * 100 + 80 * 10 + 10 * 10);
    expect(
      [for (final r in o.toPay!.rows) (r.name, r.amount)],
      [('Acme', 700.0), ('Mill', 500.0)],
    );
    expect(o.toPay!.total, 1200);
    expect(o.toPay!.purchasesWithoutPayment, 1); // the soap
    // The same balances as the Parties page.
    final parties = await db.getPartySummaries(type: PartyType.supplier);
    expect(
      parties.where((p) => p.balance < 0).fold(0.0, (s, p) => s - p.balance),
      1200,
    );
  });

  test('item sales: returns, unknown cost, order and limit', () async {
    final rice = await product();
    final salt = await product(name: 'Salt', cost: 0);
    final bill = await sell(rice, qty: 3);
    await giveBack(bill, 1);
    await sell(salt, qty: 5);
    await db.cancelBill((await sell(rice, qty: 9)).id!, reason: 'test');
    await sell(rice, at: daysAgo(1));

    final p = ReportPeriod.today();
    final rows = await db.itemSales(from: p.from, to: p.to);
    expect(
      [for (final r in rows) (r.name, r.quantity, r.sales, r.profit)],
      [('Salt', 5.0, 787.5, null), ('Rice', 2.0, 315.0, 100.0)],
    );
    final best = await db.itemSales(
      from: p.from,
      to: p.to,
      order: ItemSalesOrder.profit,
      limit: 1,
    );
    expect(best.single.productId, rice);

    // An item sold and fully returned is not listed.
    await giveBack(bill, 2);
    expect(await db.itemSales(from: p.from, to: p.to), hasLength(1));
  });

  test('customer sales group parties, names and walk-ins', () async {
    final id = await product();
    final bill = await sell(id, qty: 3, paid: 100);
    await giveBack(bill, 1, adjust: true);
    await sell(id, phone: null, name: 'Ravi');
    await sell(id, phone: null, name: 'ravi ');
    await sell(id, phone: null, name: Party.walkInName);
    await sell(id, at: daysAgo(1));

    final p = ReportPeriod.today();
    final rows = await db.customerSales(from: p.from, to: p.to);
    expect(rows, hasLength(3));
    final asha = rows.firstWhere((r) => r.name == 'Asha');
    expect(asha.partyId, isNotNull);
    expect((asha.billCount, asha.sales, asha.stillToCome), (1, 315.0, 215.0));
    final ravi = rows.firstWhere((r) => r.name?.toLowerCase() == 'ravi');
    expect((ravi.partyId, ravi.billCount, ravi.sales), (null, 2, 315.0));
    expect(rows.last.name, isNull);
    expect(rows.last.sales, 157.5);
    expect(
      await db.customerSales(from: p.from, to: p.to, limit: 1),
      hasLength(1),
    );
  });

  test('bill profits add up to the profit and loss report', () async {
    final rice = await product();
    final salt = await product(name: 'Salt', cost: 0);
    final bill = await sell(rice, qty: 3, at: daysAgo(0, 8));
    await sell(salt, at: daysAgo(0, 9));
    await giveBack(bill, 1);

    final p = ReportPeriod.today();
    final rows = await db.billProfits(from: p.from, to: p.to);
    expect(
      [for (final r in rows) (r.isReturn, r.sales, r.profit, r.costMissing)],
      [
        (true, -157.5, -50.0, false),
        (false, 157.5, null, true),
        (false, 472.5, 150.0, false),
      ],
    );
    final pl = await db.profitAndLoss(from: p.from, to: p.to);
    expect(rows.fold(0.0, (s, r) => s + (r.profit ?? 0)), pl.grossProfit);
    expect(pl.salesWithoutCost, 150);
  });
}
