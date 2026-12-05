import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/invoice/builders/parties.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/screens/store/store_profile_screen.dart';
import 'package:storely/theme/app_theme.dart';

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await db.close();
    DatabaseHelper.databaseFileName = 'store_profile_test.db';
    await deleteDatabase(await DatabaseHelper.databasePath());
  });
  tearDown(() async {
    await db.close();
    await deleteDatabase(await DatabaseHelper.databasePath());
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  test('full address joins street, city, pincode and state', () {
    final shop = ShopProfile(
      name: 'Acme',
      address: '14 Market Road',
      city: 'Pune',
      pincode: '411 001',
      stateCode: '27',
    );
    expect(shop.pincode, '411001');
    expect(shop.fullAddress, '14 Market Road, Pune - 411001, Maharashtra');
    expect(ShopProfile(name: 'A').fullAddress, isNull);
    expect(ShopProfile(name: 'A', stateCode: '7').stateCode, '07');
    expect(ShopProfile(name: 'A', stateCode: '55').stateCode, isNull);
  });

  test('all profile fields survive a save and reload', () async {
    await db.saveShopProfile(
      ShopProfile(
        name: 'Acme Traders',
        address: '14 Market Road',
        city: 'Pune',
        stateCode: '27',
        pincode: '411001',
        pan: 'aaaaa0000a',
        businessTypes: const [BusinessType.wholesaler, BusinessType.retailer],
        industryType: 'hardware',
        tdsEnabled: true,
        extraDetails: const [
          ShopExtraDetail('MSME', 'UDYAM-MH-01-0000001'),
          ShopExtraDetail('', 'dropped'),
        ],
      ),
      logo: (base64: 'aGVsbG8='),
    );
    final shop = (await db.getShopProfile())!;
    expect(shop.city, 'Pune');
    expect(shop.stateCode, '27');
    expect(shop.pincode, '411001');
    expect(shop.pan, 'AAAAA0000A');
    expect(shop.businessTypes, [
      BusinessType.retailer,
      BusinessType.wholesaler,
    ]);
    expect(shop.industryType, 'hardware');
    expect(shop.tdsEnabled, isTrue);
    expect(shop.tcsEnabled, isFalse);
    expect(shop.extraDetails, const [
      ShopExtraDetail('MSME', 'UDYAM-MH-01-0000001'),
    ]);
    final settings = await db.getBillSettings();
    expect(settings.shopLogoBase64, 'aGVsbG8=');
    expect(settings.showShopLogo, isTrue);

    // Renaming keeps every other field.
    await db.saveShopName('Acme Hardware');
    final renamed = (await db.getShopProfile())!;
    expect(renamed.name, 'Acme Hardware');
    expect(renamed.extraDetails, shop.extraDetails);
    expect(renamed.pan, 'AAAAA0000A');
  });

  test('an older shops table gains the new columns on open', () async {
    await db.close();
    final old = await databaseFactory.openDatabase(
      await DatabaseHelper.databasePath(),
    );
    await old.execute('''
      CREATE TABLE shops(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        phone TEXT,
        email TEXT,
        gstin TEXT,
        address TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT
      )
    ''');
    await old.close();

    await db.saveShopProfile(ShopProfile(name: 'Old Shop', city: 'Pune'));
    expect((await db.getShopProfile())!.city, 'Pune');
  });

  test('invoice seller block shows full address and PAN', () {
    final seller = sellerParty(
      ShopProfile(
        name: 'Acme',
        address: '14 Market Road',
        city: 'Pune',
        stateCode: '27',
        gstin: '27AAAAA0000A1Z5',
        pan: 'AAAAA0000A',
      ),
      BillSettings(),
    )!;
    expect(seller.lines, contains('14 Market Road, Pune, Maharashtra'));
    expect(seller.lines, contains('PAN: AAAAA0000A'));
  });

  testWidgets('page fills PAN and state from GSTIN and saves', (tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    late SettingsEditBaseline baseline;
    await tester.runAsync(() async {
      await db.saveShopProfile(ShopProfile(name: 'Acme'));
      baseline = await db.captureSettingsEditBaseline();
    });
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => StoreProfileScreen(
                      profile: ShopProfile(name: 'Acme'),
                      baseline: baseline,
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await _settle(tester);

    expect(find.text('Store Profile'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('store-profile-gstin')),
      '27abcde1234f1z5',
    );
    await tester.pump();
    expect(find.text('ABCDE1234F'), findsOneWidget);
    expect(find.text('Maharashtra'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('store-profile-city')),
      'Pune',
    );
    final list = find.byKey(const ValueKey('store-profile-list'));
    await tester.drag(list, const Offset(0, -1200));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('store-profile-type-${BusinessType.retailer}')),
    );
    await tester.tap(find.byKey(const ValueKey('store-profile-add-detail')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const ValueKey('store-profile-detail-name-0')),
      'Website',
    );
    await tester.enterText(
      find.byKey(const ValueKey('store-profile-detail-value-0')),
      'acme.in',
    );
    await tester.tap(find.byKey(const ValueKey('store-profile-save')));
    await _settle(tester);

    expect(result, isTrue);
    late ShopProfile saved;
    await tester.runAsync(() async => saved = (await db.getShopProfile())!);
    expect(saved.gstin, '27ABCDE1234F1Z5');
    expect(saved.pan, 'ABCDE1234F');
    expect(saved.stateCode, '27');
    expect(saved.city, 'Pune');
    expect(saved.businessTypes, [BusinessType.retailer]);
    expect(saved.extraDetails, const [ShopExtraDetail('Website', 'acme.in')]);
  });

  testWidgets('leaving with changes asks before discarding', (tester) async {
    late SettingsEditBaseline baseline;
    await tester.runAsync(
      () async => baseline = await db.captureSettingsEditBaseline(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<bool>(
                  builder: (_) => StoreProfileScreen(
                    profile: ShopProfile(name: 'Acme'),
                    baseline: baseline,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('store-profile-name')),
      'Acme 2',
    );
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var n = 0; n < 8; n++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}
