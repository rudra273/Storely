import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/products/hsn_search_sheet.dart';
import 'package:storely/services/gst_reference.dart';
import 'package:storely/theme/app_theme.dart';

/// Same shape as storelyapi's `make gst-reference` output (see its tests).
String fixture({String? asOf = '2026-12-06'}) => jsonEncode({
  'version': 1,
  'as_of': asOf,
  'sources': ['test'],
  'codes': [
    ['1006', 'Rice'],
    ['6403', 'Footwear with outer soles of rubber and uppers of leather'],
    ['640399', 'Other footwear'],
    ['6404', 'Footwear with outer soles of rubber and uppers of textile'],
    ['9954', 'Construction services'],
  ],
  'rates': [
    [
      'g-1',
      'goods',
      ['6403', '6404'],
      'Footwear',
      5,
      null,
      'sale value not exceeding Rs 2500 per pair',
      '9/2025-CT(R) Sch I S.No. 1',
      '2025-09-22',
    ],
    [
      'g-2',
      'goods',
      ['6403', '6404'],
      'Footwear',
      18,
      null,
      'sale value exceeding Rs 2500 per pair',
      '9/2025-CT(R) Sch II S.No. 2',
      '2025-09-22',
    ],
    [
      'g-3',
      'goods',
      ['640399'],
      'Other leather footwear',
      5,
      null,
      '',
      '9/2025-CT(R) Sch I S.No. 3',
      '2025-09-22',
    ],
    [
      'g-4',
      'goods',
      ['1006'],
      'Rice, special',
      1.5,
      null,
      '',
      'test',
      '2025-09-22',
    ],
    [
      's-1',
      'services',
      ['9954'],
      'Construction of a complex',
      18,
      null,
      '',
      '11/2017-CT(R) S.No. 3',
      '2025-09-22',
    ],
  ],
  'sha256': 'x',
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ref = GstReference.parse(fixture());

  test('search by code start or by every word, broad codes first', () {
    expect(ref.search('64').map((c) => c.code), ['6403', '6404', '640399']);
    expect(ref.search('footwear rubber leather').map((c) => c.code), [
      '6403',
      '640399', // through its heading 6403
    ]);
    expect(ref.search('FOOTWEAR').map((c) => c.code), [
      '6403',
      '6404',
      '640399',
    ]);
    expect(ref.search('  '), isEmpty);
    expect(ref.codeOf('9954')!.isService, isTrue);
  });

  test('words match headings too, at word starts, plurals folded', () {
    final real = GstReference.parse(
      jsonEncode({
        'version': 1,
        'as_of': '2026-12-01',
        'sources': ['test'],
        'codes': [
          ['29', 'Organic chemicals'],
          ['290250', 'Styrene'],
          ['40', 'Rubber and articles thereof'],
          ['4011', 'New pneumatic tyres, of rubber'],
          ['64', 'Footwear, gaiters and the like'],
          ['6403', 'Footwear with uppers of leather'],
          ['640399', 'Other:'],
          ['64039990', 'Other'],
          ['6402', 'Other footwear with outer soles of rubber'],
          ['6110', 'Shorts'],
          ['4819', 'Cartons, boxes and cases'],
          ['4820', 'Box files'],
        ],
        'rates': [],
        'sha256': 'x',
      }),
    );
    List<String> find(String q) => [for (final c in real.search(q)) c.code];
    // Own description first, then codes found through their headings.
    expect(find('footwear'), ['64', '6402', '6403', '640399', '64039990']);
    expect(find('leather footwear'), ['6403', '640399', '64039990']);
    expect(find('shoes'), isEmpty, reason: 'not "shorts"');
    expect(find('boxes'), ['4819', '4820']);
    expect(real.codeOf('6402')!.isVague, isFalse);
    expect(find('tyre'), ['4011'], reason: 'not "styrene"');
    expect(find('tyres rubber'), ['4011']);
    expect(find('?!'), isEmpty);
    final other = real.codeOf('64039990')!;
    expect(other.isVague, isTrue);
    expect(other.parent!.code, '6403', reason: 'skips the vague 640399');
    expect(real.codeOf('6403')!.isVague, isFalse);
  });

  test('everyday and Hindi words find official codes and their sub-codes', () {
    final withWords = GstReference.parse(
      jsonEncode({
        'version': 1,
        'as_of': '2026-12-01',
        'sources': ['test'],
        'codes': [
          ['1006', 'Rice'],
          ['100630', 'Semi-milled or wholly-milled rice'],
          ['10063020', 'Basmati rice'],
          ['8517', 'Telephone sets, including smartphones'],
          ['1001', 'Wheat and meslin'],
          ['8426', 'Cranes, mobile lifting frames'],
          ['8504', 'Static converters'],
        ],
        'rates': [],
        'words': [
          [
            ['1006'],
            ['chawal', 'चावल'],
          ],
          [
            ['8517'],
            ['mobile', 'mobile phone', 'फ़ोन'],
          ],
          [
            ['1001'],
            ['गेहूँ'],
          ],
          [
            ['8504'],
            ['mobile charger'],
          ],
        ],
        'sha256': 'x',
      }),
    );
    List<String> find(String q) => [
      for (final c in withWords.search(q)) c.code,
    ];
    expect(find('chawal'), ['1006', '100630', '10063020']);
    expect(find('चावल'), ['1006', '100630', '10063020']);
    expect(find('चाव'), ['1006', '100630', '10063020'], reason: 'word start');
    expect(find('chawal basmati'), ['10063020']);
    expect(find('mobile'), [
      '8517',
      '8426',
      '8504',
    ], reason: 'its own search word first, then descriptions');
    expect(find('फोन'), ['8517'], reason: 'nukta folded');
    expect(find('गेहूं'), ['1001'], reason: 'chandrabindu folded');
    expect(ref.search('chawal'), isEmpty, reason: 'a list without words');
  });

  test('rates most specific first, in the same order as the server', () {
    expect(ref.ratesFor('64039910').map((r) => r.id), ['g-3', 'g-1', 'g-2']);
    expect(ref.ratesFor('995411').map((r) => r.id), ['s-1']);
    expect(ref.ratesFor('0402'), isEmpty);
  });

  group('download once and keep', () {
    late Directory dir;
    late List<http.Request> requests;
    late http.Response Function(http.Request) answer;
    var now = DateTime(2026, 12, 6, 10);

    String tagOf(List<int> bytes) => '"${sha256.convert(bytes)}"';

    GstReferenceStore store({Uri? endpoint}) => GstReferenceStore(
      endpoint: endpoint ?? Uri.parse('https://api.test/v1/reference/gst'),
      folder: () async => dir,
      client: () => MockClient((request) async {
        requests.add(request);
        return answer(request);
      }),
      now: () => now,
    );

    http.Response ok(String body, {String? etag}) {
      final bytes = utf8.encode(body);
      return http.Response.bytes(
        bytes,
        200,
        headers: {'etag': etag ?? tagOf(bytes)},
      );
    }

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('gst-ref');
      requests = [];
      now = DateTime(2026, 12, 6, 10);
      answer = (_) => ok(fixture());
    });
    tearDown(() => dir.delete(recursive: true));

    test('first use downloads and keeps it; later runs stay offline', () async {
      final first = await store().load();
      expect(first.codes, hasLength(5));
      expect(requests.single.headers['accept-encoding'], 'gzip');
      expect(requests.single.headers.containsKey('if-none-match'), isFalse);

      answer = (_) => throw const SocketException('no network');
      final later = await store().load();
      expect(later.asOf, '2026-12-06');
      expect(requests, hasLength(1), reason: 'a fresh copy is not re-checked');
    });

    test(
      'a day later it re-checks with the ETag; 304 keeps the copy',
      () async {
        await store().load();
        final tag = requests.single.headers;
        expect(tag, isNotNull);
        now = now.add(const Duration(days: 2));
        answer = (_) => http.Response('', 304);
        final next = store();
        await next.load();
        await next.refresh();
        expect(
          requests.last.headers['if-none-match'],
          tagOf(utf8.encode(fixture())),
        );
        expect((await next.load()).codes, hasLength(5));
      },
    );

    test('a newer list replaces the old one', () async {
      await store().load();
      now = now.add(const Duration(days: 2));
      answer = (_) => ok(fixture(asOf: '2027-01-15'));
      final next = store();
      await next.refresh();
      expect((await next.load()).asOf, '2027-01-15');
      expect((await store().load()).asOf, '2027-01-15', reason: 'saved too');
    });

    test('offline with no copy says so', () async {
      answer = (_) => throw const SocketException('no network');
      await expectLater(
        store().load(),
        throwsA(
          isA<GstReferenceException>().having(
            (e) => e.problem,
            'problem',
            GstReferenceProblem.offline,
          ),
        ),
      );
    });

    test('a damaged download is never kept', () async {
      answer = (_) => ok(fixture(), etag: '"not-the-checksum"');
      await expectLater(store().load(), throwsA(isA<GstReferenceException>()));
      answer = (_) => http.Response(
        '{"version":9}',
        200,
        headers: {'etag': tagOf(utf8.encode('{"version":9}'))},
      );
      await expectLater(store().load(), throwsA(isA<GstReferenceException>()));
      answer = (_) => http.Response('busy', 503);
      await expectLater(store().load(), throwsA(isA<GstReferenceException>()));
      expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
    });

    test('a build without the Storely API never calls out', () async {
      final none = GstReferenceStore(
        endpoint: null,
        folder: () async => dir,
        client: () => throw StateError('no client'),
      );
      await expectLater(
        none.load(),
        throwsA(
          isA<GstReferenceException>().having(
            (e) => e.problem,
            'problem',
            GstReferenceProblem.unavailable,
          ),
        ),
      );
    });
  });

  /// Opens the sheet; the pick lands in the returned list when it closes.
  Future<List<HsnPick?>> openSheet(
    WidgetTester tester,
    String json, {
    String query = '',
  }) async {
    final picked = <HsnPick?>[];
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async => picked.add(
                await showHsnSearchSheet(
                  context,
                  initialQuery: query,
                  load: () async => GstReference.parse(json),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return picked;
  }

  testWidgets('pick a code and one of its suggested rates', (tester) async {
    final picked = await openSheet(tester, fixture());
    expect(
      find.text("Type a code or the item's name, in English or Hindi."),
      findsOneWidget,
    );
    await tester.enterText(
      find.byKey(const ValueKey('hsn-search-field')),
      'footwear',
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('hsn-result-640399')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('hsn-result-6403')));
    await tester.pumpAndSettle();
    expect(find.text('sale value exceeding Rs 2500 per pair'), findsOneWidget);
    expect(
      find.text(
        'Rates as of 2026-12-06. Suggestions only: check with your CA.',
      ),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Use 18% GST'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.text('Use 18% GST'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use 18% GST'));
    await tester.pumpAndSettle();
    expect(picked.single!.code.code, '6403');
    expect(picked.single!.rate!.id, 'g-2');
    expect(picked.single!.asOf, '2026-12-06');
  });

  testWidgets('a vague code shows the heading it sits under', (tester) async {
    final json = jsonEncode({
      'version': 1,
      'as_of': '2026-12-01',
      'sources': ['test'],
      'codes': [
        ['6403', 'Footwear with uppers of leather'],
        ['640399', 'Other'],
      ],
      'rates': [],
      'sha256': 'x',
    });
    await openSheet(tester, json, query: 'leather');
    expect(
      find.text(
        'HSN/SAC list as of 2026-12-01. No GST rate suggestions yet: '
        'check rates with your CA.',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Other · Under 6403: Footwear with uppers of leather'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('hsn-result-640399')));
    await tester.pumpAndSettle();
    expect(
      find.text('Under 6403: Footwear with uppers of leather'),
      findsOneWidget,
    );
  });

  testWidgets('use the code only', (tester) async {
    final picked = await openSheet(tester, fixture(), query: '9954');
    await tester.tap(find.byKey(const ValueKey('hsn-result-9954')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('hsn-use-code')));
    await tester.pumpAndSettle();
    expect(picked.single!.code.isService, isTrue);
    expect(picked.single!.rate, isNull);
  });

  testWidgets('rates Storely cannot bill are shown but not offered', (
    tester,
  ) async {
    await openSheet(tester, fixture(), query: '1006');
    await tester.tap(find.byKey(const ValueKey('hsn-result-1006')));
    await tester.pumpAndSettle();
    expect(find.text("Storely can't bill at this rate yet"), findsOneWidget);
    expect(find.byKey(const ValueKey('hsn-use-code')), findsOneWidget);
  });

  testWidgets('an app without the list says so', (tester) async {
    await openSheet(
      tester,
      jsonEncode({
        'version': 1,
        'as_of': null,
        'sources': [],
        'codes': [],
        'rates': [],
        'sha256': 'x',
      }),
    );
    expect(find.textContaining("isn't in this version"), findsOneWidget);
  });
}
