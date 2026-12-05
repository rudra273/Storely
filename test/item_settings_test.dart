import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/item_settings.dart';
import 'package:storely/models/pricing.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/theme/app_theme.dart';

Future<void> _settle(WidgetTester tester) async {
  // At least a few rounds, then keep going while the page is still loading:
  // the first database open of a run can take longer than a fixed wait.
  for (var n = 0; n < 8 || (n < 100 && _loading.evaluate().isNotEmpty); n++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _loading = find.byType(AppSkeletonList);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db.onDatabaseChanged = null;
    db.isAdminMutationAllowed = null;
    await db.close();
    DatabaseHelper.databaseFileName = 'item-settings.db';
    await deleteDatabase(await DatabaseHelper.databasePath());
  });

  tearDown(() async {
    await db.close();
    await deleteDatabase(await DatabaseHelper.databasePath());
    DatabaseHelper.databaseFileName = 'storely.db';
  });

  test(
    'every item setting starts off, with the serial named "Serial no."',
    () async {
      final settings = await db.getItemSettings();
      expect(settings.categoryGst, isFalse);
      expect(settings.wholesalePrice, isFalse);
      expect(settings.partyWisePrice, isFalse);
      expect(settings.serialTracking, isFalse);
      expect(settings.serialOnInvoice, isFalse);
      expect(settings.serialLabel, ItemSettings.defaultSerialLabel);
    },
  );

  test('item settings are saved for the shop', () async {
    await db.saveItemSettings(
      const ItemSettings(
        categoryGst: true,
        wholesalePrice: true,
        serialTracking: true,
        serialLabel: 'IMEI',
        serialOnInvoice: true,
      ),
    );
    final settings = await db.getItemSettings();
    expect(settings.categoryGst, isTrue);
    expect(settings.wholesalePrice, isTrue);
    expect(settings.partyWisePrice, isFalse);
    expect(settings.serialLabel, 'IMEI');
    expect(settings.serialOnInvoice, isTrue);
  });

  group('Item settings page', () {
    Future<void> pumpSettings(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ItemSettingsScreen(),
        ),
      );
      await _settle(tester);
    }

    testWidgets('switches save at once', (tester) async {
      await pumpSettings(tester);
      await _tap(tester, find.byKey(const ValueKey('item-setting-wholesale')));
      await _tap(
        tester,
        find.byKey(const ValueKey('item-setting-party-price')),
      );
      final saved = (await tester.runAsync(db.getItemSettings))!;
      expect(saved.wholesalePrice, isTrue);
      expect(saved.partyWisePrice, isTrue);
    });

    testWidgets('Category GST shows the categories and edits their GST', (
      tester,
    ) async {
      await tester.runAsync(() => db.addCategoryOption('Grocery'));
      await pumpSettings(tester);
      expect(find.byKey(const ValueKey('category-gst-Grocery')), findsNothing);

      await _tap(
        tester,
        find.byKey(const ValueKey('item-setting-category-gst')),
      );
      await _tap(tester, find.byKey(const ValueKey('category-gst-Grocery')));
      await _tap(tester, find.byKey(const ValueKey('category-tax-default')));
      await _tap(tester, find.byKey(const ValueKey('tax-gst-5')));
      await _tap(tester, find.byKey(const ValueKey('category-gst-save')));

      final pricing = await tester.runAsync(
        () => db.getCategoryPricing('Grocery'),
      );
      expect(pricing!.taxType, TaxType.taxable);
      expect(pricing.gstPercent, 5);
      expect((await tester.runAsync(db.getItemSettings))!.categoryGst, isTrue);
    });

    testWidgets('serial tracking can be renamed, e.g. to IMEI', (tester) async {
      await pumpSettings(tester);
      await _tap(tester, find.byKey(const ValueKey('item-setting-serial')));
      await _tap(
        tester,
        find.byKey(const ValueKey('item-setting-serial-name')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('serial-label')),
        'IMEI',
      );
      await _tap(tester, find.byKey(const ValueKey('serial-label-save')));

      expect(find.text('IMEI tracking'), findsOneWidget);
      final saved = (await tester.runAsync(db.getItemSettings))!;
      expect(saved.serialTracking, isTrue);
      expect(saved.serialLabel, 'IMEI');
    });

    testWidgets('holds godowns, item labels and units', (tester) async {
      await pumpSettings(tester);
      final units = find.byKey(const ValueKey('item-settings-units'));
      await tester.scrollUntilVisible(units, 240);
      expect(
        find.byKey(const ValueKey('item-settings-godowns')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('item-settings-labels')),
        findsOneWidget,
      );
      expect(units, findsOneWidget);
    });
  });

  testWidgets('the Items page opens Item settings from its top bar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: ProductsScreen(),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await _settle(tester);
    }
    await _tap(tester, find.byKey(const ValueKey('items-settings')));
    expect(find.byType(ItemSettingsScreen), findsOneWidget);
  });

  test('category pricing keeps only tax and HSN fields', () async {
    await db.addCategoryOption('Dairy');
    await db.saveCategoryPricing(
      const CategoryPricingSettings(
        name: 'Dairy',
        taxType: TaxType.exempt,
        hsnCode: '0401',
      ),
    );
    final pricing = (await db.getCategoryPricing('Dairy'))!;
    expect(pricing.taxType, TaxType.exempt);
    expect(pricing.hsnCode, '0401');
  });
}
