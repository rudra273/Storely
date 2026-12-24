import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/ai/stocker.dart';
import 'package:storely/screens/ai/stocker_columns_page.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/theme/app_theme.dart';
import 'package:storely/utils/csv_importer.dart';

import '../support/ai_contract.dart';
import '../support/fake_stocker.dart';
import '../support/test_database.dart';
import '../support/widget_io.dart';

/// What the phone's file picker returns.
class _Files {
  String text = '';

  _Files() {
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('miguelruivo.flutter.plugins.filepicker'),
          (_) async {
            final bytes = Uint8List.fromList(utf8.encode(text));
            return [
              {'name': 'list.csv', 'size': bytes.length, 'bytes': bytes},
            ];
          },
        );
  }
}

const _tally =
    'Shree Kirana Store,,,\nStock Summary,,,\n'
    'Particulars,Closing Balance,Avg. Cost,Value\nTata Salt 1kg,40 Pcs,21.50,860.00\n';

void main() {
  final db = DatabaseHelper.instance;
  late FakeStocker stocker;
  final files = _Files();
  final realStocker = Stocker.of;

  setUpAll(initTestDatabase);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db.isAdminMutationAllowed = null;
    await resetTestDatabase('stocker-$pid.db');
    stocker = FakeStocker();
    Stocker.of = (_) => stocker;
  });
  tearDown(() async {
    db.isAdminMutationAllowed = null;
    Stocker.of = realStocker;
    await disposeTestDatabase();
  });

  Future<void> show(
    WidgetTester tester,
    Widget home, {
    Size size = const Size(390, 844),
    double text = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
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

  Finder key(String name) => find.byKey(ValueKey(name));

  /// Brings [finder] to the middle of the screen, clear of the bars.
  Future<void> reach(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        120,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: .5);
    await tester.pump(const Duration(milliseconds: 100));
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await reach(tester, finder);
    await tester.tap(finder);
    await settleIo(tester);
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> openSheet(WidgetTester tester) async {
    await show(tester, const ItemSettingsScreen());
    await tap(tester, key('item-settings-ai'));
    expect(find.text('Storely Stocker'), findsOneWidget);
  }

  /// Reads a photo of a list from Item settings.
  Future<void> readList(WidgetTester tester, Json reply) async {
    await openSheet(tester);
    stocker.answers.add(reply);
    await tap(tester, key('stocker-camera'));
    await tap(tester, find.text('Read list'));
  }

  Future<Map<String, Product>> items(WidgetTester tester) async =>
      (await tester.runAsync(
        () async => {for (final p in await db.getAllProducts()) p.name: p},
      ))!;

  Finder field(int row, String label) => find.descendant(
    of: key('list-item-$row'),
    matching: find.widgetWithText(TextFormField, label),
  );

  testWidgets('Items has both ways in, and staff has neither', (tester) async {
    await show(tester, const ProductsScreen());
    Future<void> menu() => tap(tester, find.byIcon(Icons.more_vert_rounded));
    await menu();
    final ai = tester.getTopLeft(key('items-menu-ai'));
    expect(ai.dy, lessThan(tester.getTopLeft(key('items-menu-import')).dy));
    files.text = 'Item,Rate\nSoap,30\n';
    await tap(tester, key('items-menu-ai'));
    expect(find.text('2 reads left today'), findsOneWidget);
    // Headings our own rules know need no read, and the list shows the item.
    await tap(tester, key('stocker-file'));
    expect(find.text('Import 1 item(s)?'), findsOneWidget);
    await tap(tester, find.text('Import items'));
    expect(stocker.requests, isEmpty);
    expect(find.text('Soap'), findsOneWidget);

    db.isAdminMutationAllowed = () => false;
    await menu();
    expect(key('items-menu-ai'), findsNothing);
    expect(key('items-menu-import'), findsNothing);
  });

  testWidgets('a file asks before it changes the unit of an item', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final name in ['Rice', 'Sugar', 'Tea']) {
        await db.insertProduct(
          Product(name: name, sellingPrice: 50, quantity: 12, unit: 'kg'),
        );
      }
    });
    await show(
      tester,
      const ItemSettingsScreen(),
      size: const Size(360, 640),
      text: 2,
    );
    files.text =
        'Item,Qty,Rate\nSoap,3 pcs,30\nRice,40 Pcs,60\nSugar,5 pcs,45\nTea,2 pcs,70\n';
    Future<void> import() => tap(tester, key('item-settings-import'));

    // Leaving saves nothing.
    await import();
    expect(find.text('3 left to choose'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect((await items(tester)).keys, isNot(contains('Soap')));

    await import();
    await tap(tester, key('import-unit-1-leaveOut'));
    await tap(tester, key('import-unit-2-keep'));
    expect(find.text('1 left to choose'), findsOneWidget);
    await tap(tester, key('import-unit-3-change'));
    expect(tester.takeException(), isNull);
    await tester.tap(key('import-units-done'));
    await settleIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('Import 3 item(s)?'), findsOneWidget);
    await tap(tester, find.text('Import items'));

    final now = await items(tester);
    (num, String?) of(String name) => (now[name]!.quantity, now[name]!.unit);
    expect(of('Soap'), (3, 'pcs'));
    expect(of('Rice'), (12, 'kg'));
    expect(now['Rice']!.sellingPrice, 50);
    expect(of('Sugar'), (17, 'kg'));
    expect(of('Tea'), (14, 'pcs'));
  });

  testWidgets('a file with known headings works with no reads left', (
    tester,
  ) async {
    stocker.problem = 'No answer from Storely.';
    await openSheet(tester);
    expect(find.textContaining('A file can still be added'), findsOneWidget);
    files.text = 'Item,Rate\nSoap,30\n';
    await tap(tester, key('stocker-file'));
    await tap(tester, find.text('Import items'));
    expect((await items(tester))['Soap']!.sellingPrice, 30);

    // Only prices, so the stock ledger does not know this file. It still warns.
    await tap(tester, key('item-settings-import'));
    expect(find.textContaining('imported before'), findsOneWidget);
    await tap(tester, find.text('Cancel'));

    // A photo needs a read, and says why there is none.
    await tap(tester, key('item-settings-ai'));
    await tap(tester, key('stocker-camera'));
    expect(find.text('No answer from Storely.'), findsOneWidget);
    expect(stocker.requests, isEmpty);
  });

  testWidgets('Stocker proposes columns once, the owner confirms them', (
    tester,
  ) async {
    files.text = _tally;
    stocker.answers.add(stockerReply('columns', 'tally-stock-summary'));
    await openSheet(tester);
    await tap(tester, key('stocker-file'));
    expect(find.text('Check the columns'), findsOneWidget);
    expect(find.textContaining('chose these columns'), findsOneWidget);
    expect(find.textContaining('B · Closing Balance'), findsWidgets);
    expect(find.text('40 Pcs'), findsOneWidget);
    expect(stocker.requests.single['target'], 'items');
    await tap(tester, key('columns-done'));
    await tap(tester, find.text('Import items'));
    final salt = (await items(tester))['Tata Salt 1kg']!;
    expect((salt.quantity, salt.purchasePrice), (40, 21.5));

    // The same headings with other goods: shown again, but nothing is sent.
    files.text = _tally.replaceAll('Tata Salt 1kg', 'Rice');
    await tap(tester, key('item-settings-ai'));
    await tap(tester, key('stocker-file'));
    expect(find.textContaining('same headings'), findsOneWidget);
    expect(stocker.requests, hasLength(1));
    await tap(tester, key('columns-done'));
    await tap(tester, find.text('Import items'));
    expect((await items(tester)).keys, containsAll(['Rice', 'Tata Salt 1kg']));
  });

  testWidgets('without consent every column can be chosen by hand', (
    tester,
  ) async {
    stocker.agrees = false;
    ColumnChoice? chosen;
    const file = ImportFile(
      [
        ['Sugar', '25', '44'],
        ['Rice', '50', '52'],
      ],
      purchase: true,
      fileKey: 'f',
    );
    await show(
      tester,
      Builder(
        builder: (context) => TextButton(
          onPressed: () async =>
              chosen = await chooseFileColumns(context, file, stocker, 's'),
          child: const Text('Open'),
        ),
      ),
    );
    await tap(tester, find.text('Open'));
    expect(stocker.requests, isEmpty);
    expect(find.text('Choose the columns yourself.'), findsOneWidget);
    expect(
      find.text('Choose the column for Item name, Quantity, Purchase price.'),
      findsOneWidget,
    );
    await tap(tester, key('columns-headings'));
    Future<void> choose(String field, String option) async {
      await tap(
        tester,
        find.descendant(
          of: find.byWidgetPredicate(
            (w) => '${w.key}'.contains("'column-$field-"),
          ),
          matching: find.byType(DropdownButtonFormField<int?>),
        ),
      );
      await tap(tester, find.textContaining(option).last);
    }

    await choose('product_name', 'A · Sugar');
    await choose('quantity', 'B · 25');
    await choose('purchase_price', 'B · 25');
    expect(find.textContaining('chosen for both'), findsOneWidget);
    await choose('purchase_price', 'C · 44');
    await tap(tester, key('columns-done'));
    expect(chosen?.header, isNull);
    expect(chosen?.columns, {
      'product_name': 0,
      'quantity': 1,
      'purchase_price': 2,
    });
  });

  testWidgets('a list updates one item, adds one, and stock is asked for', (
    tester,
  ) async {
    await tester.runAsync(
      () => db.insertProduct(
        Product(
          name: 'Amul Butter 500g',
          sellingPrice: 270,
          purchasePrice: 250,
          quantity: 4,
          unit: 'pcs',
          hsnCode: '0405',
        ),
      ),
    );
    final reply = stockerReply('items', 'printed-price-list');
    ((reply['items'] as List)[1] as Json)['quantity'] = '6';
    await readList(tester, reply);
    expect(find.text('New item for your shop'), findsOneWidget);
    await tap(tester, key('list-add-stock')); // On, then off again.
    expect(find.text('Stock 4 → 10 pcs'), findsOneWidget);
    expect(find.text('Purchase price ₹250.00 → ₹256.00'), findsOneWidget);
    await tap(tester, key('list-add-stock'));
    expect(find.textContaining('Stock 4 →'), findsNothing);
    expect(find.text('Selling price ₹270.00 → ₹1,275.50'), findsOneWidget);
    expect(
      find.textContaining('Your purchase price stays ₹250.00'),
      findsOneWidget,
    );
    await tap(tester, key('list-save'));
    final saved = await items(tester);
    final butter = saved['Amul Butter 500g']!, parle = saved['Parle-G 100g']!;
    expect((butter.quantity, butter.sellingPrice), (4, 1275.5));
    expect((butter.purchasePrice, butter.hsnCode), (250, '0405'));
    expect((parle.quantity, parle.sellingPrice), (0, 10));
    expect((parle.purchasePrice, parle.printedMrp), (8.75, 10));
    expect((parle.gstPercent, parle.barcode), (5, '8901719100001'));

    // The same photo again, now with its stock.
    stocker.answers.add(reply);
    await tap(tester, key('item-settings-ai'));
    await tap(tester, key('stocker-gallery'));
    await tap(tester, find.text('Read list'));
    await tap(tester, key('list-add-stock'));
    await tap(tester, key('list-save'));
    expect(find.text('This list was saved before'), findsOneWidget);
    await tap(tester, find.text('Do not save'));
    expect((await items(tester))['Amul Butter 500g']!.quantity, 4);
  });

  testWidgets('one unnamed price is asked once, and doubts block saving', (
    tester,
  ) async {
    await readList(tester, stockerReply('items', 'handwritten-hindi-stock'));
    expect(find.text('Say which price this is'), findsOneWidget);
    await tap(tester, key('list-price-purchase_price'));
    // Both now need a selling price, and one purchase price was not clear.
    expect(find.text('2 still to check'), findsOneWidget);
    await tap(tester, key('list-price-selling_price'));
    expect(find.text('1 still to check'), findsOneWidget);
    await tap(tester, key('list-save'));
    expect(await items(tester), isEmpty);
    await tap(tester, find.byTooltip('This is right'));
    expect(find.text('Enter the selling price.'), findsOneWidget);
    await tester.enterText(field(1, 'Selling price (₹)'), '44');
    await tester.pumpAndSettle();
    await tap(tester, key('list-save'));
    final saved = await items(tester);
    expect(saved['चावल']!.sellingPrice, 52);
    expect(saved['चावल']!.quantity, 0);
    expect(saved['चीनी']!.sellingPrice, 44);
  });

  testWidgets('another unit and a similar name are the owner’s to settle', (
    tester,
  ) async {
    await tester.runAsync(() async {
      for (final (name, unit) in [('Parle-G 100g', 'box'), ('Butter', 'pcs')]) {
        await db.insertProduct(
          Product(name: name, sellingPrice: 100, quantity: 1, unit: unit),
        );
      }
    });
    await readList(tester, stockerReply('items', 'printed-price-list'));
    expect(find.text('2 still to check'), findsOneWidget);
    expect(find.textContaining('You count this item in box'), findsOneWidget);
    await tap(tester, find.text('Leave out').first);
    await reach(tester, find.text('Which item is this?'));
    await tap(tester, find.text('New item'));
    await tap(tester, key('list-save'));
    final saved = await items(tester);
    expect(saved['Parle-G 100g']!.sellingPrice, 100);
    expect(saved['Butter']!.sellingPrice, 100);
    expect(saved['Amul Butter 500g']!.sellingPrice, 1275.5);
  });

  testWidgets('a supplier bill or another photo adds nothing', (tester) async {
    await readList(tester, stockerReply('items', 'a-supplier-bill'));
    expect(find.textContaining('Add it in New purchase'), findsOneWidget);
    stocker.answers.add(stockerReply('items', 'not-a-list'));
    await tap(tester, find.text('Read list'));
    expect(find.textContaining('does not look like a list'), findsOneWidget);
    expect(await items(tester), isEmpty);
  });

  testWidgets('every Stocker page fits a small phone at 200% text', (
    tester,
  ) async {
    Future<void> scroll() async {
      for (var i = 0; i < 14; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -250));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(tester.takeException(), isNull);
    }

    await tester.runAsync(
      () => db.insertProduct(
        Product(name: 'Soap Bar', sellingPrice: 270, quantity: 4),
      ),
    );
    const small = Size(360, 640);
    await show(tester, const ItemSettingsScreen(), size: small, text: 2);
    await tap(tester, key('item-settings-ai'));
    expect(tester.takeException(), isNull);
    stocker.answers.add(stockerReply('items', 'wrong-values'));
    await tap(tester, key('stocker-camera'));
    await tap(tester, find.text('Read list'));
    expect(find.text('Check the items'), findsOneWidget);
    await scroll();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, find.text('Leave'));

    files.text = _tally;
    stocker.answers.add(stockerReply('columns', 'tally-stock-summary'));
    await tap(tester, key('item-settings-ai'));
    await tap(tester, key('stocker-file'));
    expect(find.text('Check the columns'), findsOneWidget);
    await scroll();
  });
}
