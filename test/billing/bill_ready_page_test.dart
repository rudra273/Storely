import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/invoice/templates/template_registry.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/billing/bill_ready_page.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';
import 'package:storely/utils/bill_pdf_generator.dart';

import '../support/pdf_fingerprint.dart';
import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  late Bill bill;
  late int productId;
  BillReadyResult? result;

  setUpAll(initTestDatabase);
  setUp(() async {
    result = null;
    CloudService.instance.state.value = const CloudState();
    await resetTestDatabase('bill-ready.db');
    productId = await db.insertProduct(
      Product(name: 'Basmati Rice', quantity: 10, sellingPrice: 100),
    );
    final item = await db.buildBillItemForProduct(
      (await db.getProductById(productId))!,
    );
    final id = await db.insertBill(
      Bill(
        customerName: 'Sunita Devi',
        totalAmount: 100,
        paidAmount: 40,
        itemCount: 1,
      ),
      [item],
    );
    bill = (await db.getBillById(id))!;
  });
  tearDown(() => CloudService.instance.state.value = const CloudState());
  tearDownAll(disposeTestDatabase);

  Finder key(String value) => find.byKey(ValueKey(value));
  String designName(WidgetTester tester) =>
      tester.widget<Text>(key('bill-ready-design-name')).data!;

  Future<void> open(
    WidgetTester tester, {
    BillSettings? settings,
    double textScale = 1,
    bool dark = false,
    Locale locale = const Locale('en'),
    double width = 390,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 1080 / width;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        darkTheme: StorelyTheme.dark(),
        themeMode: dark ? ThemeMode.dark : ThemeMode.light,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await Navigator.of(context).push(
              MaterialPageRoute<BillReadyResult>(
                builder: (_) => BillReadyPage(
                  bill: bill,
                  shop: null,
                  settings: settings ?? BillSettings(),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await settleIo(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settleIo(tester);
  }

  testWidgets('opens in the saved design and swipes through all the others', (
    tester,
  ) async {
    await open(tester, settings: BillSettings(invoiceTemplate: 'modern'));
    expect(designName(tester), 'Modern · Your default');

    final seen = {'Modern'};
    for (var i = 1; i < InvoiceTemplates.pages.length; i++) {
      await tester.fling(key('bill-ready-designs'), const Offset(-300, 0), 900);
      await settleIo(tester);
      seen.add(designName(tester));
    }
    expect(seen, {for (final t in InvoiceTemplates.pages) t.displayName});
    expect(
      tester.widget<IconButton>(key('bill-ready-next')).onPressed,
      isNull,
      reason: 'the last design has no next one',
    );
    await tester.fling(key('bill-ready-designs'), const Offset(300, 0), 900);
    await settleIo(tester);
    expect(designName(tester), isNot(contains('Your default')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('receipt paper swipes through receipt designs', (tester) async {
    await open(
      tester,
      settings: BillSettings(
        paperSize: BillSettings.paper58mm,
        thermalTemplate: 'advanced',
      ),
    );
    final own = InvoiceTemplates.thermal('advanced').displayName;
    expect(designName(tester), '$own · Your default');
    final pages =
        tester.widget<PageView>(key('bill-ready-designs')).childrenDelegate
            as SliverChildBuilderDelegate;
    expect(pages.childCount, InvoiceTemplates.thermals.length);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('WhatsApp gets the PDF in the design on screen', (tester) async {
    const channel = MethodChannel('storely/whatsapp');
    final messenger = tester.binding.defaultBinaryMessenger;
    final sent = <Map<Object?, Object?>>[];
    var installed = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'sharePdf');
      sent.add(call.arguments as Map<Object?, Object?>);
      return installed;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Future<void> send() async {
      final before = sent.length;
      await tester.tap(key('bill-ready-whatsapp'));
      await waitForIo(
        tester,
        () => sent.length > before,
        reason: 'the PDF should reach WhatsApp',
      );
      await settleIo(tester);
    }

    await open(tester);
    await send();
    await tester.tap(key('bill-ready-next'));
    await settleIo(tester);
    await send();
    final [first, second] = [
      for (final args in sent) args['bytes']! as Uint8List,
    ];
    expect(sent.first['filename'], BillPdfGenerator.filename(bill));
    expect(String.fromCharCodes(first.take(5)), '%PDF-');
    expect(pdfFingerprint(second), isNot(pdfFingerprint(first)));
    expect(find.text('Unable to open WhatsApp'), findsNothing);

    installed = false;
    await send();
    expect(find.text('Unable to open WhatsApp'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Cancel bill keeps the page open on the cancelled bill', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, key('bill-ready-cancel'));
    await tap(tester, find.widgetWithText(FilledButton, 'Cancel bill'));
    await waitForWidget(tester, find.text('Bill cancelled'));
    expect(key('bill-ready-edit'), findsNothing);
    expect(key('bill-ready-cancel'), findsNothing);
    final saved = (await tester.runAsync(() => db.getBillById(bill.id!)))!;
    expect(saved.isCancelled, isTrue);
    expect(saved.billNumber, bill.billNumber);
    await tap(tester, key('checkout-completion-done'));
    expect(result, isA<BillReadyDone>());
  });

  testWidgets('editing the customer keeps the bill and its number', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, key('bill-ready-edit'));
    await tap(tester, key('bill-ready-edit-details'));
    await tester.enterText(key('edit-bill-notes'), 'Deliver at 5');
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Save'));
    await tap(tester, find.widgetWithText(FilledButton, 'Save'));
    final saved = (await tester.runAsync(() => db.getBillById(bill.id!)))!;
    expect(saved.notes, 'Deliver at 5');
    expect(saved.isCancelled, isFalse);
    expect(saved.billNumber, bill.billNumber);
    expect(find.text('Bill Created!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('editing items asks first, then cancels and hands the bill on', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, key('bill-ready-edit'));
    await tap(tester, key('bill-ready-edit-items'));
    await tap(tester, find.text('Keep bill'));
    expect(
      (await tester.runAsync(() => db.getBillById(bill.id!)))!.isCancelled,
      isFalse,
    );

    await tap(tester, key('bill-ready-edit'));
    await tap(tester, key('bill-ready-edit-items'));
    await tap(tester, key('bill-ready-edit-items-confirm'));
    await waitForIo(tester, () => result != null, reason: 'page should close');
    final handed = result! as BillReadyEditItems;
    expect(handed.cancelledBill.uuid, bill.uuid);
    expect(handed.cancelledBill.isCancelled, isTrue);
    expect(handed.cancelledBill.items.single.productName, 'Basmati Rice');
  });

  testWidgets('staff can print and share but not edit or cancel', (
    tester,
  ) async {
    CloudService.instance.state.value = const CloudState(
      config: CloudConfig.api('https://example.test'),
      user: CloudUser(id: 'staff', email: 'staff@example.test'),
      membership: CloudMembership.member,
      shopRole: 'staff',
    );
    await open(tester);
    expect(key('bill-ready-edit'), findsNothing);
    expect(key('bill-ready-cancel'), findsNothing);
    for (final action in ['print', 'whatsapp', 'share']) {
      expect(key('bill-ready-$action'), findsOneWidget);
    }
    await tap(tester, key('checkout-completion-new'));
    expect(result, isA<BillReadyNewBill>());
  });

  for (final locale in const [Locale('en'), Locale('hi')]) {
    for (final (width, scale) in [
      (320.0, 1.0),
      (360.0, 1.0),
      (390.0, 1.0),
      (390.0, 1.1),
      (390.0, 1.3),
      (360.0, 1.3),
      (390.0, 2.0),
    ]) {
      testWidgets('fits $width dp at ${scale}x text ($locale)', (tester) async {
        await open(
          tester,
          textScale: scale,
          locale: locale,
          width: width,
          dark: scale == 2,
        );
        expect(tester.takeException(), isNull);
        for (final id in ['bill-ready-edit', 'bill-ready-cancel']) {
          expect(tester.getSize(key(id)).height, greaterThanOrEqualTo(48));
          expect(tester.getRect(key(id)).right, lessThanOrEqualTo(width));
        }
        await tap(tester, key('bill-ready-edit'));
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }
}
