import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_totals.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/pricing.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/ai/assist.dart';
import 'package:storely/services/ai/assist_tools.dart';

import '../support/test_database.dart';

/// Storely AI chat tools run read-only against this phone's SQLite.
void main() {
  final db = DatabaseHelper.instance;
  late CheckoutScope scope;
  late int rice;
  String today() => DateTime.now().toIso8601String().substring(0, 10);

  setUpAll(initTestDatabase);
  setUp(() async {
    await resetTestDatabase('assist-tools.db');
    await db.saveGlobalPricingSettings(
      const GlobalPricingSettings(gstRegistered: true),
    );
    scope = await db.captureCheckoutScope();
    rice = await db.insertProduct(
      Product(
        name: 'Rice',
        sellingPrice: 157.5,
        purchasePrice: 100,
        gstPercent: 5,
        quantity: 10,
        reorderLevel: 1,
      ),
    );
    await db.insertProduct(
      Product(name: 'Soap', sellingPrice: 40, quantity: 5, reorderLevel: 10),
    );
    await db.insertProduct(
      Product(
        name: 'Sugar',
        sellingPrice: 45,
        quantity: 50,
        unit: 'kg',
        reorderLevel: 2,
      ),
    );
    await db.insertProduct(
      Product(
        name: 'Basmati Rice',
        sellingPrice: 120,
        quantity: 20,
        unit: 'kg',
        reorderLevel: 2,
      ),
    );
    await db.insertProduct(
      Product(
        name: 'Regular Rice',
        sellingPrice: 60,
        quantity: 20,
        unit: 'kg',
        reorderLevel: 2,
      ),
    );
  });
  tearDown(disposeTestDatabase);

  /// A 3-unit invoice of Rice, as checkout saves it (₹473 incl. GST).
  Future<Bill> sell({bool paid = true, Party? customer}) async {
    final cart = await db.buildBillItemForProduct(
      (await db.getProductById(rice))!,
    );
    cart.quantity = 3;
    final item = BillTotals.taxedItem(
      cart,
      discountPercent: 0,
      gstRegistered: true,
      interState: false,
    );
    final t = BillTotals.fromTaxedItems([item], roundOff: true);
    final id = await db.insertBill(
      Bill(
        customerId: customer?.id,
        customerName: customer?.name ?? 'Walk-in Customer',
        subtotalAmount: t.subtotal,
        taxableAmount: t.taxableAmount,
        cgstAmount: t.cgstAmount,
        sgstAmount: t.sgstAmount,
        roundOffAmount: t.roundOffAmount,
        totalAmount: t.grandTotal,
        itemCount: 1,
        isPaid: paid,
        paidAmount: paid ? t.grandTotal : 0,
      ),
      [item],
    );
    return (await db.getBillById(id))!;
  }

  /// Paid bill, unpaid bill for Asha, and a 1-unit return on the paid one.
  Future<void> scenario() async {
    final asha = await db.saveParty(
      Party(name: 'Asha', type: PartyType.customer),
    );
    final paid = await sell();
    await sell(paid: false, customer: asha);
    await db.createCreditNote(
      billId: paid.id!,
      quantities: {paid.items.single.uuid: 1},
      settlement: DatabaseBills.creditNoteSettleRefund,
    );
  }

  Future<ToolResult> call(String name, Json args, {bool admin = true}) async =>
      (await AssistTools(
        db,
        scope,
        admin: admin,
      ).run(ToolCall('c1', name, args))).result;

  test('low stock lists items at or under their reorder level', () async {
    final r = await call('low_stock', {});
    expect(r.isError, isFalse);
    expect(r.result['source'], 'phone');
    expect(r.result['as_of'], isA<String>());
    final items = r.result['items'] as List;
    expect(items.map((i) => i['name']), ['Soap']);
    expect(items.single['quantity'], '5');
    expect(items.single['suggested_order_quantity'], '6');
  });

  test(
    'sales summary matches the day book and keeps collections apart',
    () async {
      await scenario();
      final book = await db.dayBook(today());
      final r = (await call('sales_summary', {
        'from': today(),
        'to': today(),
      })).result;
      expect(r['from'], today());
      expect(r['net_sales']['amount'], book.sales.toStringAsFixed(2));
      expect(r['net_sales']['amount'], '788.00');
      expect(r['net_sales']['display'], '₹788.00');
      expect(r['credit_notes']['amount'], '158.00');
      expect(r['bills'], 2);
      expect(r['average_bill']['amount'], '473.00');
      expect(r['collected']['amount'], book.collected.toStringAsFixed(2));
      expect(r['still_due']['amount'], '473.00');
    },
  );

  test('cancelled bills never count as sales', () async {
    final bill = await sell();
    await db.cancelBill(bill.id!, reason: 'Mistake');
    final r = (await call('sales_summary', {
      'from': today(),
      'to': today(),
    })).result;
    expect(r['net_sales']['amount'], '0.00');
    expect(r['bills'], 0);
  });

  test('top items are net of returns; profit matches P&L', () async {
    await scenario();
    final top = (await call('top_items', {
      'from': today(),
      'to': today(),
      'by': 'revenue',
    })).result;
    final item = (top['items'] as List).single;
    expect(item['name'], 'Rice');
    expect(item['quantity'], '5');
    expect(item['revenue']['amount'], '787.50');

    final pl = await db.profitAndLoss(from: today(), to: today());
    final profit = (await call('profit_summary', {
      'from': today(),
      'to': today(),
    })).result;
    expect(profit['gross_profit']['amount'], pl.grossProfit.toStringAsFixed(2));
    expect(profit['revenue_ex_gst']['amount'], '750.00');
  });

  test('customer dues and activity come from party balances', () async {
    await scenario();
    final dues = (await call('customer_dues', {})).result;
    expect(dues['count'], 1);
    expect(dues['total_to_collect']['amount'], '473.00');
    expect(dues['customers'].single['name'], 'Asha');

    final activity = (await call('customer_activity', {
      'name': 'ash',
      'from': today(),
      'to': today(),
    })).result;
    final asha = activity['customers'].single;
    expect(asha['to_collect']['amount'], '473.00');
    expect(asha['in_period']['bills'], 1);

    final unpaid = (await call('list_bills', {
      'from': today(),
      'to': today(),
      'status': 'unpaid',
    })).result;
    expect(unpaid['matching_bills'], 1);
    expect(unpaid['bills'].single['customer'], 'Asha');
  });

  test('an empty period is a valid empty result', () async {
    final r = await call('top_items', {
      'from': '2020-01-01',
      'to': '2020-01-31',
    });
    expect(r.isError, isFalse);
    expect(r.result['items'], isEmpty);
  });

  test('staff may only check stock, search items and propose bills', () async {
    await scenario();
    for (final tool in [
      'sales_summary',
      'customer_dues',
      'profit_summary',
      'list_bills',
    ]) {
      final r = await call(tool, {
        'from': today(),
        'to': today(),
      }, admin: false);
      expect(r.isError, isTrue, reason: tool);
    }
    final staff = await call('search_products', {
      'query': 'rice',
    }, admin: false);
    expect(staff.isError, isFalse);
    expect(
      (staff.result['items'] as List).every(
        (i) => !i.containsKey('cost_price'),
      ),
      isTrue,
    );
    final owner = await call('search_products', {'query': 'rice'});
    expect((owner.result['items'] as List).first['cost_price'], isNotNull);
  });

  test('invalid arguments are refused with a short reason', () async {
    Future<String> reason(String tool, Json args) async {
      final r = await call(tool, args);
      expect(r.isError, isTrue, reason: '$tool $args');
      return r.result['error'] as String;
    }

    expect(
      await reason('sales_summary', {'from': '2026-02-30', 'to': '2026-03-01'}),
      contains('real date'),
    );
    expect(
      await reason('sales_summary', {'from': '2025-01-01', 'to': '2026-03-01'}),
      contains('366'),
    );
    expect(
      await reason('sales_summary', {'from': '2026-03-02', 'to': '2026-03-01'}),
      contains('after'),
    );
    expect(
      await reason('sales_summary', {'from': 'today', 'to': '2026-03-01'}),
      contains('YYYY-MM-DD'),
    );
    expect(await reason('low_stock', {'limit': 51}), contains('50'));
    expect(await reason('low_stock', {'limit': 2.5}), contains('whole'));
    expect(
      await reason('top_items', {'from': today(), 'to': today(), 'by': 'x'}),
      contains('quantity'),
    );
    expect(await reason('delete_bill', {}), 'Unknown tool');
    expect(await reason('propose_bill', {'items': []}), contains('1 to 10'));
    expect(
      await reason('propose_bill', {
        'items': [
          {'mention': 'sugar', 'quantity': '-1', 'unit': 'kg'},
        ],
      }),
      contains('quantity'),
    );
  });

  test('propose_bill matches the catalog and never saves anything', () async {
    final tools = AssistTools(db, scope, admin: false);
    final before = await db.getBillsBetween('2000-01-01', '2100-01-01');
    final matched = await tools.run(
      const ToolCall('c1', 'propose_bill', {
        'customer_name': 'Ramesh',
        'items': [
          {'mention': 'chini', 'quantity': '2', 'unit': 'kg'},
        ],
      }),
    );
    expect(matched.result.isError, isFalse);
    final item = (matched.result.result['items'] as List).single;
    expect(item['status'], 'matched');
    expect(item['product'], 'Sugar');
    expect(matched.result.result['draft_total']['amount'], '90.00');
    expect(matched.draft, hasLength(1));
    expect(matched.draft!.keys.single.customerName, 'Ramesh');
    expect(matched.card!['kind'], 'bill');
    expect(matched.card!['total'], '₹90.00');

    final unclear = await tools.run(
      const ToolCall('c2', 'propose_bill', {
        'items': [
          {'mention': 'rice', 'quantity': '1', 'unit': 'kg'},
          {'mention': 'unobtainium', 'quantity': '1', 'unit': 'pc'},
        ],
      }),
    );
    final rows = unclear.result.result['items'] as List;
    expect(rows[0]['status'], 'needs_choice');
    final options = (rows[0]['options'] as List).cast<Json>();
    expect(options.take(2).map((o) => o['unit']), everyElement('kg'));
    expect(unclear.bill!.ask, hasLength(2));
    expect(rows[1]['status'], 'not_found');
    expect(unclear.draft, isNull);
    expect(unclear.result.result.containsKey('draft_total'), isFalse);

    expect(await db.getBillsBetween('2000-01-01', '2100-01-01'), before);
    final sugar = (await db.getAllProducts()).singleWhere(
      (p) => p.name == 'Sugar',
    );
    expect(sugar.quantity, 50);
  });

  test('a changed shop stops a tool before it reads', () async {
    final tools = AssistTools(
      db,
      scope,
      admin: true,
      check: () async => throw StateError('Shop changed'),
    );
    expect(tools.run(const ToolCall('c', 'low_stock', {})), throwsStateError);
  });
}
