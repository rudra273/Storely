import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/main.dart' show AppShell;
import 'package:storely/models/product.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/api_sync_backend.dart';
import 'package:storely/services/api/http_client_factory.dart';
import 'package:storely/services/api/token_store.dart';
import 'package:storely/services/app_settings_service.dart';
import 'package:storely/services/home_section_prefs.dart';
import 'package:storely/services/kpi_prefs.dart';
import 'package:storely/services/sync/cloud_sync_engine.dart';
import 'package:storely/theme/app_theme.dart';
import 'package:storely/utils/test_keys.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const capture = bool.fromEnvironment('STORELY_CAPTURE_CREATE_BILL');
  // Optional disposable Premium fixture on the emulator's host-only dev stack.
  const syncEmail = String.fromEnvironment('CREATE_BILL_SYNC_EMAIL');
  const syncPassword = String.fromEnvironment('CREATE_BILL_SYNC_PASSWORD');
  const syncShop = String.fromEnvironment('CREATE_BILL_SYNC_SHOP');

  testWidgets('four-tap checkout and owner-only quick entry', (tester) async {
    final db = DatabaseHelper.instance;
    final previousName = DatabaseHelper.databaseFileName;
    final previousPermission = db.isAdminMutationAllowed;
    await db.close();
    DatabaseHelper.databaseFileName = 'create-bill-flow-validation.db';
    final databasePath = await DatabaseHelper.databasePath();
    await deleteDatabase(databasePath);
    db.isAdminMutationAllowed = null;

    Finder keyed(String value) => find.byKey(ValueKey(value));

    Future<void> ready(Finder finder) async {
      final deadline = DateTime.now().add(const Duration(seconds: 12));
      while (finder.hitTestable().evaluate().isEmpty &&
          DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder.hitTestable(), findsOneWidget);
    }

    Future<void> tap(Finder finder) async {
      await ready(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    Future<void> waitForCheckoutToSave(Finder generate) async {
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (generate.evaluate().isNotEmpty &&
          DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(
        generate,
        findsNothing,
        reason: find
            .byType(Text)
            .hitTestable()
            .evaluate()
            .map((element) {
              return (element.widget as Text).data;
            })
            .join(' · '),
      );
    }

    Future<void> readyToGenerate(Finder generate) async {
      await ready(generate);
      final deadline = DateTime.now().add(const Duration(seconds: 10));
      while (tester.widget<FilledButton>(generate).onPressed == null &&
          DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.widget<FilledButton>(generate).onPressed, isNotNull);
    }

    Future<void> mount(String language) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: StorelyTheme.light(),
          locale: Locale(language),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const AppShell(),
        ),
      );
      await tester.pumpAndSettle();
    }

    Directory? screenshotDirectory;
    Future<void> screenshot(String name) async {
      final directory = screenshotDirectory;
      if (directory == null) return;
      final bytes = await binding.takeScreenshot(name);
      await File(path.join(directory.path, '$name.png')).writeAsBytes(bytes);
    }

    final create = find.bySemanticsIdentifier(TestKeys.navScan);
    final search = keyed('checkout-product-search');
    final checkout = find.bySemanticsIdentifier(TestKeys.scanBillBtn);
    final generate = keyed('checkout-save');
    final saveNew = keyed('checkout-save-new');
    final quickItem = keyed('checkout-quick-item');
    final amount = keyed('checkout-amount');
    final price = keyed('checkout-quick-item-price');
    final client = syncShop.isEmpty ? null : createApiHttpClient();
    try {
      final api = client == null
          ? null
          : ApiClient(
              baseUrl: Uri.parse('https://10.0.2.2'),
              httpClient: client,
              tokens: MemoryTokenStore(),
            );
      final sync = api == null
          ? null
          : CloudSyncEngine(backend: ApiSyncBackend(api), database: db);
      if (api != null && sync != null) {
        final signIn = await api.login(syncEmail, syncPassword);
        expect(signIn.needsMfa, isFalse);
        expect((await sync.sync()).conflicts, isEmpty);
        expect(await db.currentShopId(), syncShop);
        expect(await db.getAllProducts(), isEmpty);
      }
      SharedPreferences.setMockInitialValues({});
      await AppSettingsService.instance.load();
      await AppSettingsService.instance.setBillingSearchFirst(true);
      await HomeSectionPrefs.instance.load();
      await KpiPrefs.instance.load();
      await db.saveShopProfile(
        ShopProfile(
          name: 'Corner Shop',
          gstScheme: GstScheme.regular,
          gstin: '27AAPFU0939F1ZV',
        ),
      );
      final productId = await db.insertProduct(
        Product(
          name: 'Masala Chai',
          sellingPrice: 118,
          gstPercent: 18,
          quantity: 5,
        ),
      );
      final addProduct = keyed('checkout-product-add-$productId');
      var savedBills = 0;

      for (final language in ['en', 'hi']) {
        await mount(language);
        await ready(create);
        final l10n = tester.element(create).l10n;
        expect(find.text(l10n.createBillInvoice), findsNothing);
        // The old "Scan & Bill" quick action is gone (its text was removed).
        expect(
          find.text(language == 'en' ? 'Scan & Bill' : 'स्कैन और बिल'),
          findsNothing,
        );
        if (capture && screenshotDirectory == null) {
          screenshotDirectory = await getExternalStorageDirectory();
          await binding.convertFlutterSurfaceToImage();
          await tester.pumpAndSettle();
        }
        await screenshot('android-home-$language');

        await tap(create);
        expect(addProduct, findsNothing);
        final searchInput = find.descendant(
          of: search,
          matching: find.byType(EditableText),
        );
        expect(
          tester.widget<EditableText>(searchInput).focusNode.hasFocus,
          isTrue,
        );
        await screenshot('android-search-$language');
        await tester.enterText(search, 'Masala Chai');
        await tap(addProduct);
        await tap(checkout);
        // Every action, including Generate, must already be onscreen.
        await readyToGenerate(generate);
        await ready(saveNew);
        await screenshot('android-checkout-$language');
        await tap(generate);
        await waitForCheckoutToSave(generate);
        final bills = await db.getAllBills();
        expect(bills, hasLength(++savedBills));
        expect(
          bills.every((bill) => bill.totalAmount == bill.paidAmount),
          isTrue,
        );
      }

      await mount('en');
      await tap(create);
      await tap(amount);
      await tester.enterText(price, '118');
      await tap(keyed('checkout-amount-submit'));
      await tap(checkout);
      await readyToGenerate(generate);
      await tap(saveNew);
      await waitForCheckoutToSave(generate);
      await ready(amount);
      final bills = await db.getAllBills();
      expect(bills, hasLength(3));
      final amountBill = bills.singleWhere(
        (bill) => bill.items.single.productUuid == null,
      );
      expect(amountBill.items.single.quantity, 1);
      expect(amountBill.totalAmount, 118);
      expect(amountBill.cgstAmount, 9);
      expect(amountBill.sgstAmount, 9);
      expect((await db.getProductById(productId))!.quantity, 3);

      await tester.enterText(search, 'Bottle deposit');
      await tap(quickItem);
      await tester.enterText(price, '20');
      await tap(keyed('checkout-quick-item-submit'));
      final savedProduct = (await db.getAllProducts()).singleWhere(
        (item) => item.name == 'Bottle deposit',
      );
      expect(savedProduct.trackStock, isFalse);
      expect(
        (await db.cloudDirtyRows('products')).map((row) => row['uuid']),
        contains(savedProduct.uuid),
      );
      await tap(checkout);
      await readyToGenerate(generate);
      await tap(saveNew);
      await waitForCheckoutToSave(generate);
      await ready(amount);

      await tester.enterText(search, 'Delivery on this bill');
      await tap(quickItem);
      await tester.enterText(price, '30');
      await tap(keyed('checkout-quick-item-save-catalog'));
      await tap(keyed('checkout-quick-item-submit'));
      expect(
        (await db.getAllProducts()).map((item) => item.name),
        isNot(contains('Delivery on this bill')),
      );

      await tap(checkout);
      await readyToGenerate(generate);
      await tap(saveNew);
      await waitForCheckoutToSave(generate);
      await ready(amount);

      if (api != null && sync != null) {
        expect((await sync.sync()).conflicts, isEmpty);
        final detail = await api.getJson(
          '/v1/shops/$syncShop/products/${savedProduct.uuid}',
        );
        final synced = detail['product'] as Map;
        expect(synced['name'], savedProduct.name);
        expect(synced['track_stock'], isFalse);
      }

      db.isAdminMutationAllowed = () => false;
      await mount('en');
      await tap(create);
      expect(amount, findsNothing);
      await tester.enterText(search, 'Unknown item');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(quickItem, findsNothing);
      expect(tester.takeException(), isNull);
    } finally {
      client?.close();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
      await db.close();
      await deleteDatabase(databasePath);
      DatabaseHelper.databaseFileName = previousName;
      db.isAdminMutationAllowed = previousPermission;
    }
  });
}
