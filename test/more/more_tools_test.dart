import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/expense.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/screens/analytics_screen.dart';
import 'package:storely/screens/expenses_screen.dart';
import 'package:storely/screens/more/business_card.dart';
import 'package:storely/screens/more/business_card_screen.dart';
import 'package:storely/screens/more/calculator_screen.dart';
import 'package:storely/screens/more/website_request_screen.dart';
import 'package:storely/screens/more/whatsapp_marketing_screen.dart';
import 'package:storely/screens/parties_screen.dart';
import 'package:storely/screens/reports_screens.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  final shop = ShopProfile(
    name: 'Sharma General Store',
    phone: '9876543210',
    address: '12 Market Road',
    city: 'Bhubaneswar',
    stateCode: '21',
  );

  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('more_tools.db');
    await db.saveShopProfile(shop);
  });
  tearDown(disposeTestDatabase);

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> mount(
    WidgetTester tester,
    Widget screen, {
    double text = 1,
    bool dark = false,
    String locale = 'en',
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: dark ? StorelyTheme.dark() : StorelyTheme.light(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: screen,
      ),
    );
    await settleIo(tester);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    await db.saveParty(
      Party(name: 'Asha', type: PartyType.customer, phone: '9000000001'),
    );
    await db.saveParty(Party(name: 'No Phone', type: PartyType.customer));
    await db.insertBill(
      Bill(customerName: 'Asha', totalAmount: 540, isPaid: true, itemCount: 1),
      [BillItem(productName: 'Rice', sellingPriceSnapshot: 540)],
    );
    await db.insertBill(
      Bill(customerName: '', totalAmount: 1280, isPaid: false, itemCount: 1),
      [BillItem(productName: 'Oil', sellingPriceSnapshot: 1280)],
    );
    await db.saveExpense(
      Expense(date: DateTime.now(), amount: 120, category: 'Rent'),
    );
  });

  testWidgets('Day book marks unpaid bills and never adds a plus sign', (
    tester,
  ) async {
    await seed(tester);
    await mount(tester, const DayBookScreen());
    expect(
      find.descendant(of: key('day-book-in'), matching: find.text('₹540.00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: key('day-book-out'), matching: find.text('₹120.00')),
      findsOneWidget,
    );
    expect(find.text('Unpaid'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);
    expect(find.text('+₹1,280.00'), findsNothing);
    await unmount(tester);
  });

  testWidgets('Day book tells staff that supplier money is left out', (
    tester,
  ) async {
    await seed(tester);
    await mount(tester, const DayBookScreen());
    expect(key('day-book-no-suppliers'), findsNothing);
    await unmount(tester);
    final db = DatabaseHelper.instance;
    db.isJobAllowed = (job) => job != ShopJob.purchases;
    addTearDown(() => db.isJobAllowed = null);
    await mount(tester, const DayBookScreen());
    expect(key('day-book-no-suppliers'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Reports opens with sales, received and money to collect', (
    tester,
  ) async {
    await seed(tester);
    await mount(tester, const AnalyticsScreen());
    await waitForIo(
      tester,
      () => find.text('–').evaluate().isEmpty,
      reason: 'Expected the figures to load',
    );
    String text(String k) => tester.widget<Text>(key(k)).data!;
    expect(text('reports-sales'), '₹1,820.00');
    expect(text('reports-received'), '₹540.00');
    expect(text('reports-due'), '₹1,280.00');
    await tester.ensureVisible(key('report-dayBook'));
    await tester.pump();
    await tester.tap(key('report-dayBook'));
    await tester.pumpAndSettle();
    expect(find.byType(DayBookScreen), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Parties and Expenses start with one button in the middle', (
    tester,
  ) async {
    await mount(tester, const PartiesScreen());
    expect(find.byType(AppArt), findsOneWidget);
    expect(key('parties-create'), findsOneWidget);
    await mount(tester, const ExpensesScreen());
    expect(find.byType(AppArt), findsOneWidget);
    expect(key('add-expense'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('WhatsApp opens with the name filled in, only with a phone', (
    tester,
  ) async {
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMessageHandler(
      'dev.flutter.pigeon.url_launcher_android.UrlLauncherApi.launchUrl',
      (message) async => null,
    );
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      opened.add((call.arguments as Map)['url'] as String);
      return true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await seed(tester);
    await mount(
      tester,
      const WhatsAppMarketingScreen(shopName: 'Sharma General Store'),
    );
    expect(key('wa-send-No Phone'), findsNothing);
    await tester.ensureVisible(key('wa-send-Asha'));
    await tester.tap(key('wa-send-Asha'));
    await tester.pump();
    final link = Uri.parse(opened.single);
    expect(link.path, '/919000000001');
    expect(link.queryParameters['text'], startsWith('Namaste Asha,'));
    expect(link.queryParameters['text'], contains('Sharma General Store'));
    expect(find.text('Opened'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('Premium cards can be previewed but not shared on Free', (
    tester,
  ) async {
    final cloud = CloudService.instance.state;
    final original = cloud.value;
    addTearDown(() => cloud.value = original);
    cloud.value = const CloudState();
    await mount(tester, BusinessCardScreen(shop: shop));
    expect(find.text('Share card'), findsOneWidget);

    await tester.tap(key('card-jaipur'));
    await tester.pump();
    expect(find.text('Share card'), findsNothing);
    expect(key('card-premium-hint'), findsOneWidget);
    await tester.tap(key('card-share'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Premium card designs'), findsOneWidget);
    Navigator.of(tester.element(key('promo-chip'))).pop();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    // Buying Premium unlocks the open page.
    cloud.value = const CloudState(plan: CloudPlan(premium: true));
    await tester.pump();
    expect(find.text('Share card'), findsOneWidget);
    expect(key('card-premium-hint'), findsNothing);
    await unmount(tester);
  });

  testWidgets('every card holds a long name, address and GSTIN', (
    tester,
  ) async {
    final long = ShopProfile(
      name: 'Shri Venkateshwara Electricals and Hardware Trading Company',
      phone: '9876543210',
      email: 'venkateshwara.electricals.hardware@example.com',
      address: 'Shop 14, Second Floor, Old Station Market Road, Near Temple',
      city: 'Bhubaneswar',
      pincode: '751001',
      stateCode: '21',
      gstin: '21ABCDE1234F1Z5',
      gstScheme: 'regular',
    );
    for (final design in BusinessCardDesign.values) {
      await mount(
        tester,
        Center(
          child: BusinessCard(design: design, shop: long),
        ),
      );
      expect(tester.takeException(), isNull, reason: design.name);
    }
    await unmount(tester);
  });

  testWidgets('a website request opens an email with the details', (
    tester,
  ) async {
    final opened = <String>[];
    var mailApp = true;
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      opened.add((call.arguments as Map)['url'] as String);
      return mailApp;
    });
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await mount(tester, WebsiteRequestScreen(shop: shop));
    Future<void> send() async {
      await tester.ensureVisible(key('web-req-send'));
      await tester.pumpAndSettle();
      await tester.tap(key('web-req-send'));
      await tester.pumpAndSettle();
    }

    await send();
    expect(opened, isEmpty, reason: 'What the shop sells is required');
    await tester.enterText(key('web-req-sells'), 'Rice & dal');
    await tester.ensureVisible(key('web-req-orders'));
    await tester.tap(key('web-req-orders'));
    await send();
    expect(opened.single, isNot(contains('+')));
    final mail = Uri.parse(opened.single);
    expect(mail.path, 'business@rosmox.com');
    expect(
      mail.queryParameters['subject'],
      'Website request: Sharma General Store',
    );
    final body = mail.queryParameters['body']!;
    expect(body, contains('Sells: Rice & dal'));
    expect(body, contains('Needs: Take orders'));
    expect(copied, isNull);

    // Without an email app the details are copied.
    mailApp = false;
    await send();
    expect(copied, body);
    expect(find.textContaining('business@rosmox.com'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the calculator adds up', (tester) async {
    await mount(tester, const CalculatorScreen());
    for (final k in ['2', '0', '0', '+', '1', '0', '%', '=']) {
      await tester.tap(key('calc-$k'));
      await tester.pump();
    }
    expect(tester.widget<Text>(key('calc-expression')).data, '220');
    await unmount(tester);
  });

  final screens = <String, Widget>{
    'Business card': BusinessCardScreen(shop: shop),
    'Calculator': const CalculatorScreen(),
    'WhatsApp': WhatsAppMarketingScreen(shopName: shop.name),
    'Website request': WebsiteRequestScreen(shop: shop),
    'Day book': const DayBookScreen(),
    'Reports': const AnalyticsScreen(),
  };
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final (locale, dark) in [('en', false), ('hi', true)]) {
      testWidgets('$name fits at 200% text ($locale)', (tester) async {
        await seed(tester);
        await mount(tester, screen, text: 2, dark: dark, locale: locale);
        expect(tester.takeException(), isNull);
        await unmount(tester);
      });
    }
  }
}
