import 'dart:io' show pid;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/home_screen.dart';
import 'package:storely/screens/onboarding/google_link_sheet.dart';
import 'package:storely/screens/onboarding/login_screen.dart';
import 'package:storely/screens/parties_screen.dart';
import 'package:storely/screens/premium_request_screen.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/services/cloud/premium_request_service.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/services/home_section_prefs.dart';
import 'package:storely/theme/app_theme.dart';
import 'package:storely/widgets/storely_nav_bar.dart';

/// The main tabs at 200 % system text on a 390 dp phone, in light and dark:
/// nothing may overflow (see UI/visual-accessibility.md).
void main() {
  final db = DatabaseHelper.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await HomeSectionPrefs.instance.load();
    await db.close();
    DatabaseHelper.databaseFileName = 'large-text-$pid.db';
    await deleteDatabase(await DatabaseHelper.databasePath());
    await db.saveShopName('Shree Ganesh General and Kirana Store');
    await db.insertProduct(
      Product(
        name: 'Fortune Sunflower Refined Oil 1 litre pouch',
        quantity: 2,
        sellingPrice: 155,
      ),
    );
    await db.insertProduct(
      Product(name: 'Parle-G Biscuits', quantity: 0, sellingPrice: 10),
    );
    await db.saveParty(
      Party(name: 'Ramesh Kumar Wholesale Traders', type: PartyType.supplier),
    );
    await db.insertBill(
      Bill(
        customerName: 'Sunita Devi',
        totalAmount: 12345.5,
        isPaid: false,
        itemCount: 1,
      ),
      [BillItem(productName: 'Rice', sellingPriceSnapshot: 12345.5)],
    );
  });

  tearDown(() async {
    await db.close();
    await deleteDatabase(await DatabaseHelper.databasePath());
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  final screens = <String, Widget Function()>{
    'Home': () => HomeScreen(onNavigate: (_) {}, onAddProduct: () {}),
    'Items': () => const ProductsScreen(),
    'Parties': () => const PartiesScreen(),
    'Store': () => const StoreScreen(),
    'Bottom bar (Home, draft)': () => Scaffold(
      bottomNavigationBar: StorelyNavBar(
        currentIndex: 0,
        onTabTap: (_) {},
        onNewBill: () {},
        onStartBill: (_) {},
        hasDraft: true,
      ),
    ),
    'Bottom bar (More)': () => Scaffold(
      bottomNavigationBar: StorelyNavBar(
        currentIndex: 3,
        onTabTap: (_) {},
        onNewBill: () {},
        onStartBill: (_) {},
      ),
    ),
    'My business and Premium': () => Scaffold(
      body: ListView(
        children: [
          MyBusinessSection(
            name: 'Shree Ganesh General and Kirana Store',
            onOpen: () {},
            onAdd: () {},
          ),
          PremiumUpgradeCard(onUpgrade: () {}),
        ],
      ),
    ),
    'Businesses': () => BusinessesScreen(
      actions: BusinessActions(
        load: () async => const BusinessOverview(
          businesses: [
            BusinessEntry(
              shopId: 'a',
              name: 'Shree Ganesh General and Kirana Store',
              role: 'owner',
              premium: true,
              isOwner: true,
              onPhone: true,
              active: true,
            ),
            BusinessEntry(
              shopId: 'b',
              name: 'Ganesh Wholesale Traders and Distributors',
              role: 'admin',
              premium: false,
              onPhone: false,
              active: false,
            ),
          ],
          invites: [
            BusinessInvite(
              shopId: 'c',
              shopName: 'Sunita Devi Medical and General Store',
              role: 'staff',
            ),
          ],
          account: AccountPlan(
            premium: true,
            ownedBusinesses: 2,
            businessLimit: 5,
          ),
          offline: true,
        ),
        open: (_, _) async {},
        add: (_, _) async {},
        join: (_, _) async {},
      ),
    ),
    'Request Premium form': () => PremiumRequestScreen(
      requests: _FakePremiumRequests(null),
      shopId: 'a',
      shopName: 'Shree Ganesh General and Kirana Store',
      onPremiumOn: () async {},
    ),
    'Request Premium status': () => PremiumRequestScreen(
      requests: _FakePremiumRequests(
        const PremiumRequest(
          id: 'r',
          status: 'contacted',
          shopName: 'Shree Ganesh General and Kirana Store',
        ),
      ),
      shopId: 'a',
      shopName: 'Shree Ganesh General and Kirana Store',
      onPremiumOn: () async {},
    ),
    'Google link code sheet': () => Scaffold(
      body: GoogleLinkSheet(
        email: 'shree.ganesh.kirana.store@business-domain.in',
        sendCode: () async {},
        submit: (_) async {},
      ),
    ),
    'Business picker': () => BusinessPicker(
      choices: const SignInBusinesses(
        businesses: [
          CloudBusiness(
            shopId: 'a',
            name: 'Shree Ganesh General and Kirana Store',
            role: 'owner',
            isOwner: true,
          ),
          CloudBusiness(
            shopId: 'b',
            name: 'Ganesh Wholesale Traders and Distributors',
            role: 'staff',
            isOwner: false,
          ),
        ],
        invites: [],
        activeShopIsMember: false,
        phoneHasData: false,
      ),
      busy: true,
      error: 'Could not sign in. Check your internet and try again.',
      onOpen: (_) {},
      onJoin: (_) {},
    ),
  };

  for (final dark in [false, true]) {
    for (final entry in screens.entries) {
      testWidgets(
        '${entry.key} fits at 200 % text (${dark ? 'dark' : 'light'})',
        (tester) async {
          tester.view.physicalSize = const Size(1080, 2340);
          tester.view.devicePixelRatio = 1080 / 390;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MaterialApp(
              theme: StorelyTheme.light(),
              darkTheme: StorelyTheme.dark(),
              themeMode: dark ? ThemeMode.dark : ThemeMode.light,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              ),
              home: entry.value(),
            ),
          );
          await settle(tester);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await settle(tester);
        },
      );
    }
  }

  for (final locale in const [Locale('en'), Locale('hi')]) {
    testWidgets('Start a bill sheet fits at 200 % text ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 1080 / 390;
      addTearDown(tester.view.reset);
      BillStartOption? picked;
      await tester.pumpWidget(
        MaterialApp(
          theme: StorelyTheme.light(),
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            bottomNavigationBar: StorelyNavBar(
              currentIndex: 1,
              onTabTap: (_) {},
              onNewBill: () {},
              onStartBill: (option) => picked = option,
            ),
          ),
        ),
      );
      await tester.longPress(find.bySemanticsIdentifier('nav_scan'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const ValueKey('start-bill-voice')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('start-bill-scan')));
      await tester.pumpAndSettle();
      expect(picked, BillStartOption.scanBarcode);
    });
  }
}

/// Signed in, with [request] as the account's latest Premium request.
class _FakePremiumRequests extends PremiumRequestService {
  _FakePremiumRequests(this.request)
    : super(api: () => null, store: _NoDraft());

  final PremiumRequest? request;

  @override
  bool get isSignedIn => true;

  @override
  Future<PremiumRequest?> latest() async => request;
}

class _NoDraft implements PremiumDraftStore {
  @override
  Future<String?> read() async => null;
  @override
  Future<void> write(String value) async {}
  @override
  Future<void> clear() async {}
}
