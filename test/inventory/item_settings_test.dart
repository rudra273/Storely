import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/item_settings.dart';
import 'package:storely/models/pricing.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/products_screen.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await settleIo(tester);
}

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db.onDatabaseChanged = null;
    db.isAdminMutationAllowed = null;
    await resetTestDatabase('item-settings.db');
  });

  tearDown(disposeTestDatabase);

  test('a unit that items still use cannot be deleted', () async {
    await db.addUnitOption('Crate');
    final id = await db.insertProduct(
      Product(name: 'Cola', sellingPrice: 40, quantity: 0, unit: 'Crate'),
    );
    await expectLater(db.deleteUnitOption('crate'), throwsStateError);
    expect(await db.getUnits(), contains('Crate'));
    await db.deleteProduct(id);
    await db.deleteUnitOption('crate');
    expect(await db.getUnits(), isNot(contains('Crate')));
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
      await settleIo(tester);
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

    testWidgets('Categories sets a category GST and offers to update items', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await db.addCategoryOption('Grocery');
        await db.insertProduct(
          Product(
            name: 'Rice',
            category: 'Grocery',
            sellingPrice: 50,
            quantity: 0,
          ),
        );
      });
      await pumpSettings(tester);
      await _tap(
        tester,
        find.byKey(const ValueKey('item-setting-category-gst')),
      );
      await _tap(
        tester,
        find.byKey(const ValueKey('item-settings-categories')),
      );
      expect(find.byType(CategoriesScreen), findsOneWidget);
      expect(find.text('1 category'), findsOneWidget);
      expect(find.text('1 item'), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('category-row-Grocery')));
      await _tap(tester, find.byKey(const ValueKey('category-gst-5%')));
      await _tap(tester, find.byKey(const ValueKey('category-save')));
      await _tap(
        tester,
        find.byKey(const ValueKey('category-tax-update-items')),
      );

      final pricing = await tester.runAsync(
        () => db.getCategoryPricing('Grocery'),
      );
      expect(pricing!.taxType, TaxType.taxable);
      expect(pricing.gstPercent, 5);
      final rice = (await tester.runAsync(db.getAllProducts))!.single;
      expect(rice.gstPercent, 5);
      expect(find.text('GST 5%'), findsOneWidget);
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

      expect(find.text('IMEI'), findsOneWidget);
      final saved = (await tester.runAsync(db.getItemSettings))!;
      expect(saved.serialTracking, isTrue);
      expect(saved.serialLabel, 'IMEI');
    });

    testWidgets('holds godowns, item labels, units and low-stock alert', (
      tester,
    ) async {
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
      expect(
        find.byKey(const ValueKey('item-settings-low-stock')),
        findsOneWidget,
      );
      expect(units, findsOneWidget);
    });

    testWidgets('low-stock alert updates threshold and is read-only for staff', (
      tester,
    ) async {
      await pumpSettings(tester);
      final row = find.byKey(const ValueKey('item-settings-low-stock'));
      expect(find.descendant(of: row, matching: find.text('5')), findsOneWidget);
      await _tap(tester, row);
      await tester.enterText(
        find.byKey(const ValueKey('low-stock-threshold-input')),
        '12',
      );
      await _tap(tester, find.byKey(const ValueKey('low-stock-threshold-save')));
      expect(await tester.runAsync(db.getLowStockThreshold), 12);
      expect(
        find.descendant(of: row, matching: find.text('12')),
        findsOneWidget,
      );

      db.isAdminMutationAllowed = () => false;
      await pumpSettings(tester);
      await _tap(tester, row);
      expect(
        find.byKey(const ValueKey('low-stock-threshold-input')),
        findsNothing,
      );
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
      await settleIo(tester);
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

  group('Categories', () {
    Future<void> pumpCategories(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 2200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CategoriesScreen(),
        ),
      );
      await settleIo(tester);
    }

    test('deleting a category keeps its items, with no category', () async {
      await db.addCategoryOption('Dairy');
      final id = await db.insertProduct(
        Product(name: 'Milk', category: 'Dairy', sellingPrice: 30, quantity: 0),
      );
      final deletion = await db.deleteCategoryOption('Dairy');
      expect(deletion!.itemIds, [id]);
      expect(await db.getCategories(), isEmpty);
      final milk = (await db.getAllProducts()).single;
      expect(milk.name, 'Milk');
      expect(milk.category, isNull);
      expect((await db.getCategoryItemCounts())[''], 1);

      // A new category of the same name starts empty.
      await db.addCategoryOption('Dairy');
      expect((await db.getCategoryItemCounts())['Dairy'], 0);
    });

    test('undo brings the category and its items back', () async {
      await db.addCategoryOption('Dairy');
      await db.saveCategoryPricing(
        const CategoryPricingSettings(
          name: 'Dairy',
          taxType: TaxType.taxable,
          gstPercent: 5,
        ),
      );
      await db.insertProduct(
        Product(name: 'Milk', category: 'Dairy', sellingPrice: 30, quantity: 0),
      );
      final deletion = await db.deleteCategoryOption('Dairy');
      await db.restoreCategory(deletion!);
      expect(await db.getCategories(), ['Dairy']);
      expect((await db.getAllProducts()).single.category, 'Dairy');
      expect((await db.getCategoryPricing('Dairy'))!.gstPercent, 5);
    });

    test('renaming moves the items and refuses a taken name', () async {
      await db.addCategoryOption('Dairy');
      await db.addCategoryOption('Snacks');
      await db.insertProduct(
        Product(name: 'Milk', category: 'Dairy', sellingPrice: 30, quantity: 0),
      );
      await db.updateCategoryOption('Dairy', 'Milk products');
      expect((await db.getAllProducts()).single.category, 'Milk products');
      await expectLater(
        db.updateCategoryOption('Milk products', 'snacks'),
        throwsA(isA<DuplicateNameException>()),
      );
    });

    testWidgets('add refuses a duplicate name, ignoring case', (tester) async {
      await tester.runAsync(() => db.addCategoryOption('Grocery'));
      await pumpCategories(tester);
      await _tap(tester, find.byKey(const ValueKey('categories-add')));
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'grocery',
      );
      await _tap(tester, find.byKey(const ValueKey('category-save')));
      expect(find.text('"grocery" already exists'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('category-name')),
        'Bakery',
      );
      await _tap(tester, find.byKey(const ValueKey('category-save')));
      expect(await tester.runAsync(db.getCategories), ['Bakery', 'Grocery']);
      expect(find.text('2 categories'), findsOneWidget);
    });

    testWidgets('delete with items asks first, then Undo restores', (
      tester,
    ) async {
      await tester.runAsync(() async {
        await db.addCategoryOption('Dairy');
        await db.insertProduct(
          Product(
            name: 'Milk',
            category: 'Dairy',
            sellingPrice: 30,
            quantity: 0,
          ),
        );
      });
      await pumpCategories(tester);
      await _tap(tester, find.byKey(const ValueKey('category-row-Dairy')));
      await _tap(tester, find.byKey(const ValueKey('category-delete')));
      expect(
        find.text('The 1 item in it stays. It moves to No category.'),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const ValueKey('category-delete-confirm')));
      expect(await tester.runAsync(db.getCategories), isEmpty);
      expect(find.byKey(const ValueKey('category-row-none')), findsOneWidget);
      expect(find.text('No categories yet'), findsOneWidget);

      await _tap(tester, find.byKey(const ValueKey('category-undo')));
      expect(await tester.runAsync(db.getCategories), ['Dairy']);
      expect(find.byKey(const ValueKey('category-row-Dairy')), findsOneWidget);
    });
  });
}
