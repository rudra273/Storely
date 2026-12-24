import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/l10n/app_localizations_en.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/ai/ai_notice.dart';
import 'package:storely/services/ai/ai_messages.dart' show AiAccess;
import 'package:storely/services/ai/item_match.dart';
import 'package:storely/services/ai/stocker.dart';
import 'package:storely/services/import_memory.dart';
import 'package:storely/utils/csv_importer.dart';

import '../support/ai_contract.dart';
import '../support/fake_cloud.dart';
import '../support/fake_stocker.dart';

ImportFile _file(List<List<String>> rows, {bool purchase = false}) =>
    ImportFile(rows, purchase: purchase, fileKey: 'f' * 64);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('access says how many reads are left, and not when it is missing', () {
    final json = aiAccessReply();
    expect(AiAccess.fromJson(json).readsLeft, isNull);
    for (final (available, left, expected) in [
      (true, 4, 4),
      (true, 0, 0),
      (false, 0, 0),
      (false, 4, null),
    ]) {
      final access = {
        ...json,
        'stocker': {'available': available, 'reads_left': left},
      };
      expect(messageProblem('access', access), isNull);
      expect(AiAccess.fromJson(access).readsLeft, expected);
    }
  });

  test('photo requests of both jobs fit the contract', () {
    for (final bill in [true, false]) {
      final request = stockerPhotos('k', bill: bill, photos: [testPhoto]);
      expect(messageProblem('stocker_request', request), isNull);
    }
    final other = Uint8List.fromList([1]);
    expect(photosKey([testPhoto, other]), photosKey([other, testPhoto]));
    expect(photosKey([testPhoto]), isNot(photosKey([other])));
  });

  test('every item list reply is read, and nothing outside it', () {
    for (final c in aiCases('stocker_items')) {
      final json = stockerReply('items', c['id'] as String);
      expect(messageProblem('stocker_reply', json), isNull);
      final read = ItemListReading.fromJson(json);
      final items = (c['reply'] as Json?)?['items'] as List? ?? const [];
      expect(read.items, hasLength(items.length));
      expect(read.isBill, c['status'] == 'is_a_bill');
      for (final (i, item) in read.items.indexed) {
        for (final field in listItemFields) {
          expect(item[field], (items[i] as Json)[field]);
        }
        expect(item.unclear, ((items[i] as Json)['unclear'] as List).toSet());
      }
    }
    final good = stockerReply('items', 'printed-price-list');
    final item = (good['items'] as List).first as Json;
    for (final bad in [
      {...good, 'job': 'bill'},
      {...good, 'items': <Object>[]},
      {
        ...good,
        'items': [
          {...item, 'selling_price': '1,275'},
        ],
      },
      {
        ...good,
        'items': [
          {...item, 'paid': 'yes'},
        ],
      },
    ]) {
      expect(() => ItemListReading.fromJson(bad), throwsFormatException);
    }
  });

  test('every columns case is sent and answered for the right rows', () {
    for (final c in aiCases('stocker_columns')) {
      final rows = [
        for (final row in c['rows'] as List) (row as List).cast<String>(),
      ];
      // Blank rows are not sent, but the answer is for the whole file.
      final head = FileHead.of(
        _file([[], ...rows], purchase: c['target'] == 'purchase'),
      );
      final request = head.request('k', purchase: c['target'] == 'purchase');
      expect(messageProblem('stocker_request', request), isNull);
      expect(request['target'], c['target']);
      expect(request['rows'], rows);
      final choice = head.choice(stockerReply('columns', c['id'] as String));
      final reply = c['reply'] as Json?;
      expect(choice == null, reply == null);
      if (reply == null) continue;
      final header = reply['header_row'] as int?;
      expect(choice!.header, header == null ? null : header + 1);
      expect(choice.columns, {
        for (final e in (reply['columns'] as Json).entries)
          if (e.value != null) e.key: e.value,
      });
    }
    final head = FileHead.of(
      _file([
        ['A', 'B'],
      ]),
    );
    final outside = stockerReply('columns', 'no-headings');
    expect(() => head.choice(outside), throwsFormatException);
  });

  test('only the first 15 rows are sent, padded and cut', () {
    final head = FileHead.of(
      _file([
        for (var i = 0; i < 30; i++) ...[
          [for (var c = 0; c < (i == 0 ? 60 : 3); c++) '$i ${'अ' * 100}'],
          ['', ' '],
        ],
      ]),
    );
    expect(head.rows, hasLength(15));
    expect(head.rows.map((r) => r.length).toSet(), {40});
    expect(head.rows.first.first.runes.length, 80);
    expect(head.at.last, 28);
    expect(
      messageProblem('stocker_request', head.request('k', purchase: false)),
      isNull,
    );
  });

  test('only a clear name or code is certain', () {
    Product item(int id, String name, {String? barcode}) => Product(
      id: id,
      uuid: name,
      name: name,
      barcode: barcode,
      quantity: 0,
      sellingPrice: 1,
    );
    final catalog = [
      item(1, 'Tata Salt', barcode: '890'),
      item(2, 'Tata Salt Lite'),
    ];
    ({Product? sure, List<Product> options}) match(Json fields) =>
        matchListItem(
          PhotoFields.read(
            {
              for (final f in listItemFields) f: fields[f],
              'unclear': fields['unclear'] ?? <String>[],
            },
            {for (final f in listItemFields) f: null},
          ),
          catalog: catalog,
          matcher: ItemMatcher(catalog),
        );
    expect(match({'name': 'tata  salt'}).sure?.id, 1);
    expect(match({'name': 'Salt packet', 'barcode': '890'}).sure?.id, 1);
    for (final doubt in [
      {'name': 'Tata Salt Lit'},
      {
        'name': 'Tata Salt',
        'unclear': ['name'],
      },
      {'name': 'Tata Salt Lite', 'barcode': '890'},
    ]) {
      expect(match(doubt).sure, isNull);
      expect(match(doubt).options, isNotEmpty);
    }
    expect(match({'name': 'Umbrella'}).options, isEmpty);
  });

  test(
    'confirmed columns are kept for the same headings, without rows',
    () async {
      const memory = ImportMemory('shop');
      final file = _file([
        ['Shree Kirana'],
        ['Particulars', 'Closing', 'Std'],
        ['Secret item', '4', '20'],
      ]);
      const choice = ColumnChoice(1, {'product_name': 0, 'selling_price': 2});
      await memory.keepColumns(file, choice);
      // Another title and other goods, but the same headings one row higher.
      final next = _file([
        ['Particulars', 'Closing', 'Std', ''],
        ['Rice', '1', '50'],
      ]);
      final found = await memory.columnsFor(next);
      expect(found?.header, 0);
      expect(found?.columns, choice.columns);
      expect(await const ImportMemory('other').columnsFor(next), isNull);
      expect(
        await memory.columnsFor(_file(next.rows.cast(), purchase: true)),
        isNull,
      );
      final prefs = await SharedPreferences.getInstance();
      final kept = jsonEncode([for (final k in prefs.getKeys()) prefs.get(k)]);
      expect(kept, isNot(contains('Secret')));
    },
  );

  testWidgets('Stocker asks for its own consent, once', (tester) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    final asked = confirmStockerNotice(context, actor: 'u1');
    await tester.pumpAndSettle();
    final l = AppLocalizationsEn();
    expect(l.aiNoticeStocker, allOf(contains('photos'), contains('15 rows')));
    expect(find.text(l.aiNoticeStocker), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ai-notice-agree')));
    await tester.pumpAndSettle();
    expect(await asked, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'storely_ai_notice.stocker.u1'});
    if (!context.mounted) return;
    expect(await confirmStockerNotice(context, actor: 'u1'), isTrue);
  });
}
