import 'dart:convert';

import 'package:excel/excel.dart' as xl;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/purchase_document.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/reports_screens.dart';
import 'package:storely/services/ca_files.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  final october = DateTime(2026, 10);
  late int rice;

  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('ca_files.db');
  });
  tearDown(() async {
    db.isAdminMutationAllowed = null;
    db.isJobAllowed = null;
    await disposeTestDatabase();
  });

  /// October: 10 bought in, 2 sold on credit, a supplier bill part paid, tea.
  /// November: 3 more sold, the customer pays, the supplier is paid.
  Future<void> seed() async {
    await db.saveShopProfile(
      ShopProfile(
        name: 'Sharma Kirana',
        gstin: '27ABCDE1234F1Z5',
        gstScheme: GstScheme.regular,
      ),
    );
    rice = await db.insertProduct(
      Product(name: 'Rice', quantity: 10, purchasePrice: 40, sellingPrice: 59),
    );
    final asha = await db.saveParty(
      Party(name: 'Asha', phone: '9000000001', type: PartyType.customer),
    );
    final gupta = await db.saveParty(
      Party(name: 'Gupta Traders', type: PartyType.supplier),
    );
    final sql = await db.database;
    await sql.update('stock_movements', {'created_at': '2026-10-02T10:00:00'});
    await sql.update('parties', {'created_at': '2026-10-01T10:00:00'});
    Future<void> sell(DateTime at, double quantity) => db.insertBill(
      Bill(
        customerId: asha.id,
        customerUuid: asha.uuid,
        customerName: 'Asha',
        customerPhone: '9000000001',
        taxableAmount: 50 * quantity,
        cgstAmount: 4.5 * quantity,
        sgstAmount: 4.5 * quantity,
        totalAmount: 59 * quantity,
        isPaid: false,
        itemCount: 1,
        createdAt: at,
      ),
      [
        BillItem(
          productId: rice,
          productName: 'Rice',
          unit: 'kg',
          sellingPriceSnapshot: 59,
          costSnapshot: 40,
          gstPercentSnapshot: 18,
          gstSnapshot: 9,
          taxableValueSnapshot: 50,
          cgstAmountSnapshot: 4.5,
          sgstAmountSnapshot: 4.5,
          quantity: quantity,
        ),
      ],
    );
    await sell(DateTime(2026, 10, 10, 11), 2);
    await sell(DateTime(2026, 11, 5, 11), 3);
    final bill = (await sql.query(
      'bills',
      where: "created_at LIKE '2026-10%'",
    )).single;
    await sql.insert('bill_payments', {
      'uuid': 'pay-1',
      'shop_id': bill['shop_id'],
      'bill_uuid': bill['uuid'],
      'amount': 118.0,
      'payment_method': 'upi',
      'received_at': '2026-11-03T10:00:00',
      'created_at': '2026-11-03T10:00:00',
      'updated_at': '2026-11-03T10:00:00',
    });
    await sql.update(
      'bills',
      {'paid_amount': 118.0, 'balance_due': 0.0, 'payment_status': 'paid'},
      where: 'uuid = ?',
      whereArgs: [bill['uuid']],
    );
    await sql.insert('purchase_documents', {
      'uuid': 'p1',
      'shop_id': bill['shop_id'],
      'origin': 'web',
      'sync_state': 'synced',
      'created_at': '2026-10-12T10:00:00',
      'purchase_date': '2026-10-12',
      'payload': jsonEncode({
        'uuid': 'p1',
        'purchase_date': '2026-10-12',
        'created_at': '2026-10-12T10:00:00',
        'supplier_uuid': gupta.uuid,
        'supplier_name': 'Gupta Traders',
        'invoice_number': '=77',
        'subtotal': '100.00',
        'tax_amount': '18.00',
        'total': '118.00',
        'payment_status': 'paid',
        'paid_amount': '118.00',
        'balance_due': '0.00',
        'items': [
          {
            'uuid': 'l1',
            'movement_uuid': 'm1',
            'product_uuid': 'x',
            'product_name': 'Rice',
            'quantity': '2.5',
            'unit_cost': '40',
            'amount': '100.00',
          },
        ],
        'payments': [
          {
            'uuid': 'sp1',
            'payment_date': '2026-10-12',
            'amount': '50.00',
            'payment_method': 'cash',
          },
          {
            'uuid': 'sp2',
            'payment_date': '2026-11-02',
            'amount': '68.00',
            'payment_method': 'bank',
          },
        ],
      }),
    });
    await db.saveExpense(
      Expense(date: DateTime(2026, 10, 15), amount: 30, category: 'Tea'),
    );
  }

  /// The row of [sheet] that starts with [first], without its label.
  List<Object?> row(CaSheets sheets, String sheet, String first) =>
      sheets[sheet]!.firstWhere((r) => r.first == first).sublist(1);

  test('a past month is not changed by what happened later', () async {
    await seed();
    final data = await CaMonth.load(october);

    expect(data.stock.single.quantity, 8);
    expect(data.stock.single.costValue, 320);
    // Everything is paid today; at the end of October it was not.
    final balances = data.sheets(CaFile.balances);
    expect(row(balances, 'Customers', 'Asha'), [
      '919000000001',
      '',
      118.0,
      0.0,
    ]);
    expect(row(balances, 'Suppliers', 'Gupta Traders'), ['', '', 0.0, 68.0]);

    final money = data.sheets(CaFile.money);
    expect(row(money, 'Summary', 'Total'), [0.0, 80.0, -80.0]);

    final november = await CaMonth.load(DateTime(2026, 11));
    expect(november.stock.single.quantity, 5);
    expect(
      row(november.sheets(CaFile.balances), 'Customers', 'Asha').sublist(2),
      [177.0, 0.0],
    );
    expect(november.balances.where((b) => b.isSupplier), isEmpty);
    expect(row(november.sheets(CaFile.money), 'Summary', 'Total'), [
      118.0,
      68.0,
      50.0,
    ]);
  });

  test('GST inside an item cost is on the purchase sheet, less returns', () {
    PurchaseDocument bill(String amount, Map<String, dynamic> line) =>
        PurchaseDocument.fromJson({
          'uuid': 'p',
          'purchase_date': '2026-10-12',
          'created_at': '2026-10-12T10:00:00',
          'subtotal': amount,
          'total': amount,
          'items': [
            {
              'uuid': 'l',
              'movement_uuid': 'm',
              'product_uuid': 'x',
              'product_name': 'Oil',
              'quantity': '10',
              'unit_cost': '118',
              'amount': amount,
              'line_tax': '180.00',
              'gst_percent': '18',
              ...line,
            },
          ],
          'returns': [
            {
              'uuid': 'r',
              'purchase_uuid': 'p',
              'return_date': '2026-10-20',
              'tax_amount': '0.00',
              'items': [
                {'purchase_item_uuid': 'l', 'quantity': '2'},
              ],
            },
          ],
        });
    final typed = {'rate': '100', 'rate_includes_tax': false};
    final inside = bill('1180.00', typed);
    expect(inside.gstTotal, '180.00');
    expect(inside.returnGst(inside.returns.single), '36.00');
    expect(
      bill('1180.00', {'rate': '118', 'rate_includes_tax': true}).gstTotal,
      '180.00',
    );
    // Five boxes of two, one unit of ten free, 80 off.
    expect(
      bill('1180.00', {
        'quantity': '11',
        'free_quantity': '1',
        'pack_size': '2',
        'rate': '216',
        'line_discount': '80',
        'rate_includes_tax': false,
      }).gstTotal,
      '180.00',
    );
    // Cost kept before GST: the bill's own GST amount already has it.
    expect(bill('1000.00', typed).gstTotal, '0.00');

    final shop = ShopProfile(name: 'S', gstScheme: GstScheme.regular);
    final month = CaMonth(
      month: october,
      today: october,
      shop: shop,
      bills: const [],
      purchases: [inside],
      purchaseReturns: [
        (
          entry: inside.returns.single,
          gst: inside.returnGst(inside.returns.single),
        ),
      ],
      profit: const ProfitAndLoss(
        sales: 0,
        costOfGoods: 0,
        gstCollected: 0,
        expensesByCategory: {},
      ),
    );
    final sheet = month.sheets(CaFile.gstSummary);
    expect(row(sheet, '4 GST on purchases', 'Total').last, 144.0);
    expect(month.purchasesWithoutGstin, hasLength(1));
  });

  test('GST files agree with each other and keep unknown tax apart', () async {
    await seed();
    final data = await CaMonth.load(october);
    final summary = data.sheets(CaFile.gstSummary);
    expect(row(summary, '3.1 Sales', '(a) Taxable sales, less returns'), [
      100.0,
      0.0,
      9.0,
      9.0,
      0.0,
    ]);
    expect(row(summary, '4 GST on purchases', 'Total').sublist(4), [
      0.0,
      0.0,
      0.0,
      18.0,
      18.0,
    ]);
    final hsn = data.sheets(CaFile.gstr1)['hsn(b2c)']!;
    expect(hsn, hasLength(2));
    expect(row(data.sheets(CaFile.sales), 'Bills', 'Total')[13], 118.0);
  });

  test('a return to a supplier adds up, and an adjusted bill reads well', () {
    final purchase = PurchaseDocument.fromJson({
      'uuid': 'p',
      'purchase_date': '2026-10-12',
      'created_at': '2026-10-12T10:00:00',
      'subtotal': '1000.00',
      'tax_amount': '180.00',
      'discount_amount': '100.00',
      'items': [
        {
          'uuid': 'l',
          'movement_uuid': 'm',
          'product_uuid': 'x',
          'product_name': 'Oil',
          'quantity': '10',
          'unit_cost': '100',
          'amount': '1000.00',
          'rate': '100',
          'rate_includes_tax': false,
          'line_tax': '180.00',
          'gst_percent': '18',
        },
      ],
      'returns': [
        {
          'uuid': 'r',
          'purchase_uuid': 'p',
          'return_date': '2026-10-20',
          'subtotal': '200.00',
          'tax_amount': '36.00',
          'discount_amount': '20.00',
          'total': '216.00',
          'items': [
            {'purchase_item_uuid': 'l', 'quantity': '2'},
          ],
        },
      ],
    });
    final entry = purchase.returns.single;
    // The return's own GST, not counted a second time from the bill line.
    expect(purchase.returnGst(entry), '36.00');
    Bill adjusted(String number, String type, {double cess = 0}) => Bill(
      billNumber: number,
      documentType: type,
      customerName: 'Asha',
      cessAmount: cess,
      totalAmount: 100,
      paymentMethod: 'credit_note',
      isPaid: true,
      itemCount: 1,
      createdAt: DateTime(2026, 10, 20),
    );
    CaMonth month(List<Bill> bills) => CaMonth(
      month: october,
      today: october,
      shop: ShopProfile(name: 'S', gstScheme: GstScheme.regular),
      bills: bills,
      purchases: [purchase],
      purchaseReturns: [(entry: entry, gst: purchase.returnGst(entry))],
      profit: const ProfitAndLoss(
        sales: 0,
        costOfGoods: 0,
        gstCollected: 0,
        expensesByCategory: {},
      ),
    );
    final data = month([
      adjusted('CN/1', Bill.documentCreditNote),
      adjusted('INV/1', Bill.documentInvoice, cess: 5),
    ]);
    expect(
      row(
        data.sheets(CaFile.purchases),
        'Returned to supplier',
        'Total',
      ).sublist(2),
      [200.0, 36.0, 20.0, 216.0],
    );
    final bills = data.sheets(CaFile.sales)['Bills']!;
    final payment = bills.first.indexOf('Payment');
    expect(bills[1][payment], 'Adjusted on bill');
    expect(bills[2][payment], 'Credit note');
    expect(data.hasCess, isTrue);
    expect(month(const []).hasCess, isFalse);
  });

  test('fixing an item or supplier fixes the files, not the bill', () async {
    await seed();
    var data = await CaMonth.load(october);
    expect(data.itemsWithoutHsn, [(productId: rice, name: 'Rice')]);
    expect(data.purchasesWithoutGstin, hasLength(1));

    final sql = await db.database;
    await sql.update('products', {'hsn_code': '1006'});
    await sql.update('parties', {
      'gstin': '29AAAAA0000A1Z5',
    }, where: "party_type = 'supplier'");
    data = await CaMonth.load(october);
    expect(data.itemsWithoutHsn, isEmpty);
    expect(data.purchasesWithoutGstin, isEmpty);
    expect(data.sheets(CaFile.gstr1)['hsn(b2c)']![1].first, '1006');
    // Another state: the whole tax is IGST.
    expect(
      row(
        data.sheets(CaFile.gstSummary),
        '4 GST on purchases',
        'Total',
      ).sublist(4),
      [18.0, 0.0, 0.0, 0.0, 18.0],
    );
    expect(data.live.single.items.single.hsnCodeSnapshot, isNull);
  });

  test('every file is made, and typed text cannot run in Excel', () async {
    await seed();
    final data = await CaMonth.load(october);
    expect(data.files, CaFile.values);
    for (final file in data.files) {
      final bytes = await data.bytes(file);
      expect(
        ascii.decode(bytes.sublist(0, 4), allowInvalid: true),
        startsWith(file.extension == 'pdf' ? '%PDF' : 'PK'),
        reason: file.name,
      );
    }
    final book = xl.Excel.decodeBytes(await data.bytes(CaFile.purchases));
    expect(book.sheets.keys, contains('Supplier bills'));
    expect(book.sheets['Supplier bills']!.rows[1][1]!.value.toString(), "'=77");
    expect(data.nameOf(CaFile.gstr1), 'GSTR1_27ABCDE1234F1Z5_Oct-2026.xlsx');
  });

  test('without GST or purchases, those files are left out', () async {
    await seed();
    await db.saveShopProfile(ShopProfile(name: 'Sharma Kirana'));
    db.isJobAllowed = (job) => job == ShopJob.reports;
    final data = await CaMonth.load(october);
    expect(data.files, isNot(contains(CaFile.gstr1)));
    expect(data.files, isNot(contains(CaFile.purchases)));
    expect(data.itemsWithoutHsn, isEmpty);
    expect(data.sheets(CaFile.balances).keys, isNot(contains('Suppliers')));
    // Only the tea: supplier payments are not this person's to see.
    expect(data.money.single.amount, -30);
  });

  Future<void> mount(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double scale = 1,
    bool dark = false,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 1080 / 390;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? StorelyTheme.dark() : StorelyTheme.light(),
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: CaFilesScreen(month: october),
      ),
    );
    await settleIo(tester);
  }

  Finder key(String value) => find.byKey(ValueKey(value));

  testWidgets('files can be left out, and Fix opens the item', (tester) async {
    await tester.runAsync(seed);
    await mount(tester);
    expect(find.text('1 item sold without an HSN code'), findsOneWidget);
    expect(find.text('Share 9 files with your CA'), findsOneWidget);
    await tapVisible(tester, key('ca-file-gstr1'));
    expect(find.text('Share 8 files with your CA'), findsOneWidget);

    await tester.scrollUntilVisible(
      key('ca-fix-items'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapVisible(tester, key('ca-fix-items'));
    await tapVisible(tester, key('ca-item-$rice'));
    expect(find.byType(ItemFormScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  });

  testWidgets('the cess note shows only when a bill has cess', (tester) async {
    await tester.runAsync(seed);
    await mount(tester);
    expect(find.textContaining('have cess'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(
      () async => (await db.database).update('bills', {'cess_amount': 3.0}),
    );
    await mount(tester);
    expect(find.textContaining('have cess'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  });

  testWidgets('staff without Reports are told to ask the owner', (
    tester,
  ) async {
    final cloud = CloudService.instance;
    final original = cloud.state.value;
    addTearDown(() => cloud.state.value = original);
    cloud.state.value = const CloudState(
      config: CloudConfig.api('https://test.invalid'),
      user: CloudUser(id: 's', email: 's@test.invalid'),
      membership: CloudMembership.member,
      shopRole: 'staff',
      shopJobs: {ShopJob.billing},
    );
    await mount(tester);
    expect(key('ask-owner'), findsOneWidget);
    expect(key('ca-share'), findsNothing);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    for (final dark in [false, true]) {
      testWidgets('fits at 200% text ($locale, ${dark ? 'dark' : 'light'})', (
        tester,
      ) async {
        await tester.runAsync(seed);
        await mount(tester, locale: locale, scale: 2, dark: dark);
        for (var i = 0; i < 8; i++) {
          await tester.drag(find.byType(ListView), const Offset(0, -500));
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
        await settleIo(tester);
      });
    }
  }
}
