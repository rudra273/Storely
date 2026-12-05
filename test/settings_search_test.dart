import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/settings_search.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/invoice_numbering.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/store/printer_setup_screen.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

void main() {
  final db = DatabaseHelper.instance;
  final cloud = CloudService.instance;
  late CloudState original;
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  setUp(() async {
    original = cloud.state.value;
    SharedPreferences.setMockInitialValues({});
    await db.close();
    DatabaseHelper.databaseFileName = 'settings-search-test.db';
    await deleteDatabase(await DatabaseHelper.databasePath());
    await db.saveShopName('Private Sapphire Shop');
  });
  tearDown(() async {
    cloud.state.value = original;
    await db.close();
    await deleteDatabase(await DatabaseHelper.databasePath());
    DatabaseHelper.databaseFileName = 'storely.db';
  });
  test('task aliases use literal labels in both languages', () {
    for (final pair in [
      (' GSTIN ', SettingsSearchTarget.shopProfile),
      ('दुकान की जानकारी', SettingsSearchTarget.shopProfile),
      ('threshold', SettingsSearchTarget.lowStock),
      ('न्यूनतम स्टॉक', SettingsSearchTarget.lowStock),
      ('footer', SettingsSearchTarget.billSettings),
      ('paper size', SettingsSearchTarget.billSettings),
      ('template', SettingsSearchTarget.billSettings),
      ('theme colour', SettingsSearchTarget.billSettings),
      ('color', SettingsSearchTarget.billSettings),
      ('copies', SettingsSearchTarget.billSettings),
      ('numbering', SettingsSearchTarget.billSettings),
      ('prefix', SettingsSearchTarget.billSettings),
      ('बिल सेटिंग्स', SettingsSearchTarget.billSettings),
      ('printer', SettingsSearchTarget.printer),
      ('usb', SettingsSearchTarget.printer),
      ('test print', SettingsSearchTarget.printer),
      ('ब्लूटूथ', SettingsSearchTarget.printer),
      ('कर और कीमतें', SettingsSearchTarget.taxPricing),
      ('GST', SettingsSearchTarget.taxPricing),
      ('theme', SettingsSearchTarget.appSettings),
      ('report a problem', SettingsSearchTarget.help),
      ('समस्या', SettingsSearchTarget.help),
      ('premium', SettingsSearchTarget.premium),
      ('Appearance & language', SettingsSearchTarget.appSettings),
      ('दिखावट और भाषा', SettingsSearchTarget.appSettings),
      ('catalog', SettingsSearchTarget.categories),
      ('Data & security', SettingsSearchTarget.appSettings),
      ('Help & about', SettingsSearchTarget.privacy),
    ]) {
      expect(matchesSettingsSearch(pair.$1, pair.$2), isTrue);
    }
    expect(
      matchesSettingsSearch('printer', SettingsSearchTarget.appSettings),
      isFalse,
    );
    expect(
      matchesSettingsSearch('.*', SettingsSearchTarget.billSettings),
      isFalse,
    );
    expect(
      matchesSettingsSearch(
        'Private Sapphire Shop',
        SettingsSearchTarget.shopProfile,
      ),
      isFalse,
    );
    expect(
      matchesSettingsSearch('   ', SettingsSearchTarget.billSettings),
      isTrue,
    );
  });

  test(
    'next bill preview skips collisions, uses device letter and never reserves a number',
    () async {
      final now = DateTime.now();
      final fy = InvoiceNumbering.financialYear(now);
      await db.saveDefaultInvoiceSeriesSettings(
        const InvoiceSeriesSettings(nextSequence: 4),
      );
      await db.setDeviceCode(await db.currentShopId(), 'B');
      await db.insertBill(
        Bill(billNumber: 'INV/$fy/B0004', totalAmount: 100, itemCount: 0),
        [],
      );

      expect(await db.previewNextBillNumber(date: now), 'INV/$fy/B0005');
      expect(await db.previewNextBillNumber(date: now), 'INV/$fy/B0005');
      expect((await db.getDefaultInvoiceSeriesSettings()).nextSequence, 4);

      final saved = await db.insertBill(
        Bill(createdAt: now, totalAmount: 100, itemCount: 0),
        [],
      );
      expect((await db.getBillById(saved))!.billNumber, 'INV/$fy/B0005');
      final nextYear = DateTime(now.year + (now.month >= 4 ? 1 : 0), 4, 1);
      final nextFY = InvoiceNumbering.financialYear(nextYear);
      expect(
        await db.previewNextBillNumber(date: nextYear),
        'INV/$nextFY/B0001',
      );
    },
  );

  Future<void> ready(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 150 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(finder, findsWidgets);
  }

  final search = find.byKey(const ValueKey('store-settings-search'));
  Finder label(String text) =>
      find.byWidgetPredicate((w) => w is Text && w.data == text);
  Future<void> mount(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
  }) async {
    tester.view.physicalSize = const Size(1000, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const StoreScreen(),
      ),
    );
    await ready(tester, search);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  testWidgets(
    'filter never indexes values, aliases open same editor and clearing restores rows',
    (tester) async {
      await mount(tester);
      final before = await tester.runAsync(db.captureSettingsEditBaseline);
      await tester.enterText(search, 'Private Sapphire Shop');
      await tester.pump();
      expect(label('No matching settings'), findsOneWidget);
      expect(label('Private Sapphire Shop'), findsNothing);
      await tester.enterText(search, 'threshold');
      await tester.pump();
      expect(label('Low-stock alert'), findsOneWidget);
      expect(label('Bill Settings'), findsNothing);
      expect(label('Billing'), findsNothing);
      await tester.tap(label('Low-stock alert'));
      await ready(tester, label('Needs Attention'));
      await tester.tap(label('Cancel'));
      await tester.pumpAndSettle();
      expect(await tester.runAsync(db.captureSettingsEditBaseline), isNotNull);
      expect(
        (await tester.runAsync(db.captureSettingsEditBaseline))!.toLocalMap(),
        before!.toLocalMap(),
      );
      await tester.enterText(search, 'report a problem');
      await tester.pump();
      expect(label('Help & support'), findsOneWidget);
      expect(label('INVENTORY'), findsNothing);
      await tester.enterText(search, '');
      await tester.pump();
      expect(label('Bill Settings'), findsOneWidget);
      expect(label('Low-stock alert'), findsOneWidget);
      expect(label('Storely Premium'), findsOneWidget);
      expect(label('SETTINGS'), findsOneWidget);
      await unmount(tester);
    },
  );
  testWidgets(
    'staff hidden team stays hidden and role transition clears search but sync flags do not',
    (tester) async {
      cloud.state.value = const CloudState(
        config: CloudConfig.api('https://test.invalid'),
        user: CloudUser(id: 'staff', email: 'staff@test.invalid'),
        membership: CloudMembership.member,
        shopRole: 'staff',
      );
      await mount(tester);
      final english = lookupAppLocalizations(const Locale('en'));
      final account = label(english.storeGroupAccountData.toUpperCase());
      expect(
        tester.getTopLeft(account).dy,
        greaterThan(
          tester.getTopLeft(label(english.storeGroupSettings.toUpperCase())).dy,
        ),
      );
      expect(
        tester.getTopLeft(label('staff@test.invalid')).dy,
        greaterThan(tester.getTopLeft(account).dy),
      );
      expect(label(english.storeSyncNow), findsOneWidget);
      await tester.enterText(search, 'members');
      await tester.pump();
      expect(label('No matching settings'), findsOneWidget);
      expect(label('Team Members'), findsNothing);
      cloud.state.value = cloud.state.value.copyWith(
        phase: CloudSyncPhase.syncing,
      );
      await tester.pump();
      expect(tester.widget<TextField>(search).controller!.text, 'members');
      cloud.state.value = cloud.state.value.copyWith(shopRole: 'owner');
      await tester.pump();
      expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      await tester.enterText(search, 'members');
      await tester.pump();
      expect(label('Team Members'), findsOneWidget);
      expect(label('Cloud Backup & Sync'), findsNothing);
      await tester.enterText(search, '');
      await tester.pump();
      expect(label(english.storeSyncing), findsOneWidget);
      await unmount(tester);
    },
  );
  testWidgets(
    'a stale account cannot open a previously matched settings editor',
    (tester) async {
      await mount(tester);
      await tester.enterText(search, 'threshold');
      await tester.pump();
      expect(label('Low-stock alert'), findsOneWidget);
      await tester.runAsync(
        () => db.setCloudSyncState('preference_owner', 'different-owner'),
      );
      await tester.tap(label('Low-stock alert'));
      await ready(tester, label('Shop changed. Search settings again.'));
      expect(label('Needs Attention'), findsNothing);
      expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      await unmount(tester);
    },
  );
  testWidgets(
    'Hindi Billing rows show the thermal design and open the existing settings pages',
    (tester) async {
      await tester.runAsync(
        () => db.saveBillSettings(
          BillSettings(
            paperSize: BillSettings.paper80mm,
            thermalTemplate: 'compact',
          ),
        ),
      );
      await mount(tester, locale: const Locale('hi'));
      final hindi = lookupAppLocalizations(const Locale('hi'));
      final preview = await tester.runAsync(db.previewNextBillNumber);
      expect(label(preview!), findsOneWidget);
      expect(label(hindi.storeDesignCompact), findsOneWidget);
      expect(label(hindi.prNotChosen), findsOneWidget);
      expect(
        tester.getTopLeft(label(hindi.bsTitle)).dy,
        lessThan(tester.getTopLeft(label(hindi.storeTaxPricing)).dy),
      );
      expect(
        tester.getTopLeft(label(hindi.storeTaxPricing)).dy,
        lessThan(tester.getTopLeft(label(hindi.prTitle)).dy),
      );

      await tester.enterText(search, 'USB');
      await tester.pump();
      expect(label(hindi.prTitle), findsOneWidget);
      expect(label(hindi.storeAppSettings), findsNothing);
      await tester.tap(label(hindi.prTitle));
      await ready(tester, find.byType(PrinterSetupScreen));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.enterText(search, 'कीमतें');
      await tester.pump();
      expect(label(hindi.storeTaxPricing), findsOneWidget);
      await tester.tap(label(hindi.storeTaxPricing));
      await ready(tester, find.byType(ItemSettingsScreen));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      await tester.enterText(search, hindi.storeAppearanceLanguage);
      await tester.pump();
      await tester.tap(label(hindi.storeAppSettings));
      await ready(tester, label(hindi.storeLock));
      final appearance = label(hindi.storeAppearanceLanguage.toUpperCase());
      final security = label(hindi.storeSecurity.toUpperCase());
      expect(appearance, findsOneWidget);
      expect(security, findsOneWidget);
      expect(
        tester.getTopLeft(appearance).dy,
        lessThan(tester.getTopLeft(label(hindi.storeTheme)).dy),
      );
      expect(
        tester.getTopLeft(label(hindi.language)).dy,
        lessThan(tester.getTopLeft(security).dy),
      );
      expect(
        tester.getTopLeft(security).dy,
        lessThan(tester.getTopLeft(label(hindi.storeLock)).dy),
      );
      expect(label(hindi.prTitle), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await unmount(tester);
    },
  );
}
