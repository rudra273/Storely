import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/about_app_screen.dart';
import 'package:storely/screens/bills_screen.dart';
import 'package:storely/screens/parties_screen.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/qr_sheet_screen.dart';
import 'package:storely/screens/store/bill_settings/theme_color_picker.dart';
import 'package:storely/screens/supplier_payments_screen.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(() {
    initTestDatabase();
    PackageInfo.setMockInitialValues(
      appName: 'Storely',
      packageName: 'com.storely',
      version: '1.1.0',
      buildNumber: '12',
      buildSignature: '',
    );
  });
  setUp(() => resetTestDatabase('polish_test.db'));
  tearDown(disposeTestDatabase);

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Locale locale = const Locale('en'),
    bool dark = false,
    double text = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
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
          ).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: home,
      ),
    );
    await settleIo(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  Color? colorOf(WidgetTester tester, Finder finder) =>
      tester.widget<Text>(finder).style?.color;

  testWidgets('party page uses the list colours; only payments are green', (
    tester,
  ) async {
    late int id;
    await tester.runAsync(() async {
      final party = await db.saveParty(
        Party(name: 'Asha', phone: '9876543210', openingBalance: 250),
      );
      id = party.id!;
      final bill = await db.insertBill(
        Bill(
          customerName: 'Asha',
          customerPhone: '9876543210',
          totalAmount: 900,
          itemCount: 1,
          isPaid: false,
          paidAmount: 0,
        ),
        [BillItem(productName: 'Rice', quantity: 1, sellingPriceSnapshot: 900)],
      );
      await db.recordCustomerPayment(
        billIds: [bill],
        amount: 400,
        paymentMethod: 'cash',
      );
    });
    await show(tester, PartyDetailScreen(partyId: id), dark: true);
    final context = tester.element(find.text('To collect'));
    expect(
      colorOf(tester, find.text('To collect')),
      AppColors.dangerOf(context),
    );
    expect(
      colorOf(tester, find.text('−₹400.00')),
      AppColors.successOf(context),
    );
    expect(colorOf(tester, find.text('+₹900.00')), AppColors.labelOf(context));
    await close(tester);
  });

  testWidgets('a loss says Loss and the sheet closes after saving', (
    tester,
  ) async {
    late int id;
    late String number;
    await tester.runAsync(() async {
      id = await db.insertBill(
        Bill(
          customerName: 'Asha',
          totalAmount: 800,
          itemCount: 1,
          isPaid: true,
          paidAmount: 800,
        ),
        [
          BillItem(
            productName: 'Rice',
            quantity: 1,
            sellingPriceSnapshot: 800,
            costSnapshot: 950,
            taxableValueSnapshot: 800,
            profitSnapshot: -150,
          ),
        ],
      );
      number = (await db.getBillById(id))!.billNumber;
    });
    await show(tester, const BillsScreen());
    await tapVisible(tester, find.text(number));
    await settleIo(tester);

    Future<void> openProfit() async {
      await tester.tap(
        find.byWidgetPredicate((w) => w is PopupMenuButton).last,
      );
      await settleIo(tester);
      await tester.tap(find.text('View Profit'));
      await settleIo(tester);
    }

    await openProfit();
    final loss = find.text('Loss');
    expect(colorOf(tester, loss), AppColors.dangerOf(tester.element(loss)));
    expect(find.text('Net Loss'), findsOneWidget);

    // Save can be reached above the keyboard.
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await settleIo(tester);
    await tester.ensureVisible(find.text('Save Commission'));
    await tester.pump();
    expect(
      tester.getBottomLeft(find.text('Save Commission')).dy,
      lessThan(480),
    );
    await tester.enterText(find.byType(TextField).last, '5');
    await tester.tap(find.text('Save Commission'));
    await settleIo(tester);
    tester.view.resetViewInsets();
    await settleIo(tester);
    expect(find.text('Save Commission'), findsNothing);
    expect(find.text('Commission saved for this bill'), findsOneWidget);

    // Opening it again shows what was saved.
    await openProfit();
    expect(find.text('5.00'), findsOneWidget);
    await close(tester);
  });

  testWidgets('label copies can be typed and follow the buttons', (
    tester,
  ) async {
    late Product product;
    await tester.runAsync(() async {
      final id = await db.insertProduct(
        Product(name: 'Soap', sellingPrice: 30, quantity: 7),
      );
      product = (await db.getProductById(id))!;
    });
    await show(tester, QrSheetScreen(products: [product]));
    expect(find.text('1 label · 1 item'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('labels-choose-products')));
    await settleIo(tester);
    final field = find.byKey(ValueKey('copies-${product.id}'));
    Finder shows(String text) =>
        find.descendant(of: field, matching: find.text(text));

    await tester.enterText(field, '50');
    await tester.pump();
    await tester.tap(find.byTooltip('More'));
    await tester.pump();
    expect(shows('51'), findsOneWidget);
    await tester.enterText(field, '999');
    await tester.pump();
    expect(shows('500'), findsOneWidget);
    await tester.tap(find.text('Match stock'));
    await tester.pump();
    expect(shows('7'), findsOneWidget);
    await tester.enterText(field, '');
    await tester.pump();
    expect(shows(''), findsOneWidget);
    await tester.enterText(field, '50');
    await tester.tap(find.text('Done'));
    await settleIo(tester);
    expect(find.text('50 labels · 1 item'), findsOneWidget);
    await close(tester);
  });

  testWidgets('bill colour dots have a full touch area', (tester) async {
    await show(
      tester,
      Scaffold(body: ThemeColorPicker(value: null, onChanged: (_) {})),
    );
    for (final dot in find.byType(InkResponse).evaluate()) {
      final box = dot.renderObject! as RenderBox;
      expect(box.size.height, greaterThanOrEqualTo(48));
    }
    await close(tester);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('changed pages fit at 200% text in $locale', (tester) async {
      late Product product;
      late Party supplier;
      await tester.runAsync(() async {
        final id = await db.insertProduct(
          Product(
            name: 'Basmati Rice 25 kg bag',
            sellingPrice: 1249.5,
            purchasePrice: 1310.25,
            quantity: 2.5,
            unit: 'kg',
          ),
        );
        product = (await db.getProductById(id))!;
        supplier = await db.saveParty(
          Party(name: 'Gupta Traders', type: PartyType.supplier),
        );
      });
      for (final page in <Widget>[
        const AboutAppScreen(),
        SupplierPaymentsScreen(supplier: supplier, isCloudLinkedOverride: true),
        PartyDetailScreen(partyId: supplier.id!),
        ItemDetailsScreen(
          product: product,
          categories: const [],
          units: const [],
          scanBarcode: (_) async => null,
        ),
      ]) {
        await show(tester, page, locale: locale, text: 2);
        expect(tester.takeException(), isNull, reason: '$page');
        await close(tester);
      }
      await show(
        tester,
        QrSheetScreen(products: [product]),
        locale: locale,
        text: 2,
      );
      await tester.tap(find.byKey(const ValueKey('labels-choose-products')));
      await settleIo(tester);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }
}
