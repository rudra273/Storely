import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_totals.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/pricing.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/shop_job.dart';

import '../support/test_database.dart';

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);

  setUp(() async {
    await resetTestDatabase();
    // Registered shop, 5% GST, price = cost 100 + 50% margin = 150 + GST.
    await db.saveGlobalPricingSettings(
      const GlobalPricingSettings(gstRegistered: true),
    );
  });

  tearDown(() async {
    await resetTestDatabase();
  });

  Future<int> product() => db.insertProduct(
    Product(
      name: 'Rice',
      sellingPrice: 157.5,
      purchasePrice: 100,
      gstPercent: 5,
      quantity: 10,
    ),
  );

  /// A 3-unit invoice the way checkout saves it. 157.50 each incl. 5% GST.
  Future<Bill> sell(
    int productId, {
    bool paid = true,
    DateTime? createdAt,
  }) async {
    final cart = await db.buildBillItemForProduct(
      (await db.getProductById(productId))!,
    );
    cart.quantity = 3;
    final item = BillTotals.taxedItem(
      cart,
      discountPercent: 0,
      gstRegistered: true,
      interState: false,
    );
    final t = BillTotals.fromTaxedItems([item]);
    final id = await db.insertBill(
      Bill(
        customerName: 'Asha',
        customerPhone: '9876543210',
        subtotalAmount: t.subtotal,
        taxableAmount: t.taxableAmount,
        cgstAmount: t.cgstAmount,
        sgstAmount: t.sgstAmount,
        totalAmount: t.grandTotal,
        itemCount: 1,
        isPaid: paid,
        paidAmount: paid ? t.grandTotal : 0,
        createdAt: createdAt,
      ),
      [item],
    );
    return (await db.getBillById(id))!;
  }

  String today() => DateTime.now().toIso8601String().substring(0, 10);

  Future<void> scenario() async {
    final productId = await product();
    final paid = await sell(productId); // taxable 450, cost 300, total 472.50
    await sell(productId, paid: false); // 472.50 owed
    await db.createCreditNote(
      billId: paid.id!,
      quantities: {paid.items.single.uuid: 1},
      settlement: DatabaseBills.creditNoteSettleRefund,
    );
    await db.saveExpense(
      Expense(date: DateTime.now(), amount: 200, category: 'Tea & snacks'),
    );
    await db.saveExpense(
      Expense(
        date: DateTime.now(),
        amount: 500,
        category: 'Rent',
        paymentMethod: 'upi',
      ),
    );
  }

  test('day book: bills, money in and out, net cash', () async {
    await scenario();
    final book = await db.dayBook(today());
    expect(book.bills, hasLength(3));
    expect(book.paymentsByMethod['cash'], closeTo(472.5 - 157.5, 0.01));
    expect(book.totalExpenses, 700);
    // Cash in 472.50, refund 157.50, tea 200 (rent was UPI).
    expect(book.netCash, closeTo(115, 0.01));
  });

  test('day book counts supplier payments and refunds', () async {
    await scenario();
    final sql = await db.database;
    await sql.insert('purchase_documents', {
      'uuid': 'p1',
      'shop_id': await db.currentShopId(),
      'origin': 'web',
      'sync_state': 'synced',
      'created_at': '${today()}T10:00:00',
      'purchase_date': today(),
      'payload': jsonEncode({
        'uuid': 'p1',
        'purchase_date': today(),
        'created_at': '${today()}T10:00:00',
        'supplier_name': 'Gupta',
        'subtotal': '100.00',
        'items': [
          {
            'uuid': 'l',
            'movement_uuid': 'm',
            'product_uuid': 'x',
            'product_name': 'Rice',
            'quantity': '1',
            'unit_cost': '100',
            'amount': '100.00',
          },
        ],
        'payments': [
          for (final (id, day, method, amount) in [
            ('a', today(), 'cash', '60.00'),
            ('b', today(), 'upi', '40.00'),
            ('c', '2020-01-01', 'cash', '999.00'),
          ])
            {
              'uuid': id,
              'payment_date': day,
              'payment_method': method,
              'amount': amount,
            },
        ],
        'returns': [
          {
            'uuid': 'r',
            'return_date': today(),
            'refund_amount': '10.00',
            'refund_method': 'cash',
          },
        ],
      }),
    });
    var book = await db.dayBook(today());
    expect(book.totalExpenses, 700);
    expect(book.paidToSuppliers, 100);
    expect(book.wentOut, 800);
    expect(book.cameIn, closeTo(book.collected + 10, 0.001));
    // 115 as above, less 60 in cash, plus the 10 back.
    expect(book.netCash, closeTo(65, 0.001));

    db.isJobAllowed = (job) => job != ShopJob.purchases;
    addTearDown(() => db.isJobAllowed = null);
    book = await db.dayBook(today());
    expect(book.suppliersHidden, isTrue);
    expect(book.wentOut, 700);
    expect(book.netCash, closeTo(115, 0.001));
  });

  test('a bill cancelled later leaves the earlier stock whole', () async {
    final id = await product();
    final sql = await db.database;
    await sql.update('stock_movements', {'created_at': '2026-10-01T10:00:00'});
    final sold = await sell(id, createdAt: DateTime(2026, 10, 5));
    final kept = await sell(id, createdAt: DateTime(2026, 10, 6));
    // Partly returned, the return cancelled, then the bill itself.
    final note = await db.createCreditNote(
      billId: sold.id!,
      quantities: {sold.items.single.uuid: 1},
      settlement: DatabaseBills.creditNoteSettleRefund,
    );
    Future<double> held([String? asOf]) async =>
        (await db.stockValuation(asOf: asOf)).single.quantity;
    expect(await held('2026-10-31'), 4);
    await db.cancelBill(note, reason: 'Mistake');
    await db.cancelBill(sold.id!, reason: 'Mistake');
    expect(await held('2026-10-31'), 7);
    expect(await held('2026-10-05'), 10);
    final now = (await db.getProductById(id))!.quantity;
    expect(now, 7);
    expect(await held(), now);
    expect(await held(today()), now);
    expect(kept.items.single.quantity, 3);
  });

  test('P&L is net of returns and expenses, ex-GST', () async {
    await scenario();
    final pl = await db.profitAndLoss(from: today(), to: today());
    expect(pl.sales, closeTo(750, 0.01));
    expect(pl.costOfGoods, closeTo(500, 0.01));
    expect(pl.grossProfit, closeTo(250, 0.01));
    expect(pl.gstCollected, closeTo(37.5, 0.01));
    expect(pl.expenses, 700);
    expect(pl.netProfit, closeTo(-450, 0.01));
    expect(pl.expensesByCategory.keys.first, 'Rent');
  });

  test('receivables ageing buckets and stock valuation', () async {
    final productId = await product();
    await sell(productId, paid: false);
    await sell(
      productId,
      paid: false,
      createdAt: DateTime.now().subtract(const Duration(days: 40)),
    );
    final ageing = await db.receivablesAgeing();
    expect(ageing, hasLength(1));
    expect(ageing.single.customerName, 'Asha');
    expect(ageing.single.buckets[0], closeTo(472.5, 0.01));
    expect(ageing.single.buckets[2], closeTo(472.5, 0.01));
    expect(ageing.single.total, closeTo(945, 0.01));

    final stock = await db.stockValuation();
    expect(stock.single.quantity, 4);
    expect(stock.single.costValue, 400);
  });

  test('tax summary is net of credit notes, by rate', () async {
    await scenario();
    final rows = await db.taxSummary(from: today(), to: today());
    expect(rows.single.rate, 5);
    expect(rows.single.taxable, closeTo(750, 0.01));
    expect(rows.single.cgst, closeTo(18.75, 0.02));
    expect(rows.single.sgst, closeTo(18.75, 0.02));
    expect(rows.single.igst, 0);
  });

  test('purchase register lists stock bought, not opening stock', () async {
    final id = await product(); // 10 opening stock at 100
    final rice = (await db.getProductById(id))!;
    await db.restockProduct(
      rice.copyWith(purchasePrice: 110, purchaseBatchNo: 'R7'),
      quantityAdded: 5,
      purchaseDate: DateTime.now(),
    );
    final rows = await db.purchaseRegister(from: today(), to: today());
    final restock = rows.single;
    expect(restock.batchNo, 'R7');
    expect(restock.quantity, 5);
    expect(restock.unitCost, 110);
    expect(restock.amount, 550);
    expect(restock.fromBill, isFalse);
  });
}
