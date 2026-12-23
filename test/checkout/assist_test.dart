import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/l10n/app_localizations_en.dart';
import 'package:storely/l10n/app_localizations_hi.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/ai/ai_notice.dart';
import 'package:storely/screens/ai/storely_ai.dart';
import 'package:storely/services/ai/ai_messages.dart';
import 'package:storely/services/ai/ai_tools.dart';
import 'package:storely/services/ai/item_match.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test(
    'A paper bill flags unclear lines and keeps the original for review',
    () {
      const text = 'Rice 2 45\nMilk 1 30\nTotal 120';
      final proposal = paperBillPreview(text);
      expect(proposal['rows'][2]['warn'], true);
      expect(proposal['ocr'], text);
      expect(proposal['total'], '₹120.00');
    },
  );

  test('The notice names both providers in both languages', () {
    for (final l in [AppLocalizationsEn(), AppLocalizationsHi()]) {
      expect(l.aiNoticeProviders, contains('Google'));
      expect(l.aiNoticeProviders, contains('OpenAI'));
      expect(l.aiNoticeSpeech, contains('Android'));
    }
  });

  testWidgets('The notice is shown once per account and version', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    late BuildContext page;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) {
            page = context;
            return const Scaffold();
          },
        ),
      ),
    );
    Future<bool> ask(String actor, int version, {String? tap}) async {
      final answer = confirmAiNotice(page, actor: actor, version: version);
      await tester.pumpAndSettle();
      final notice = find.byKey(const ValueKey('ai-notice'));
      expect(notice, tap == null ? findsNothing : findsOneWidget);
      if (tap != null) {
        await tester.tap(find.text(tap));
        await tester.pumpAndSettle();
      }
      return answer;
    }

    final l = AppLocalizationsEn();
    expect(await ask('u1', 1, tap: l.aiNoticeLater), isFalse);
    expect(await ask('u1', 1, tap: l.aiNoticeAgree), isTrue);
    expect(await ask('u1', 1), isTrue);
    expect(await ask('u2', 1, tap: l.aiNoticeAgree), isTrue);
    expect(await ask('u1', 2, tap: l.aiNoticeAgree), isTrue);
    expect(await ask('u1', 2), isTrue);
  });

  final catalog = [
    for (var i = 1; i <= 500; i++)
      Product(id: i, name: 'Unrelated $i', quantity: 1),
    Product(id: 501, name: 'Regular Rice', quantity: 2, unit: 'kg'),
    Product(id: 502, name: 'Basmati चावल', quantity: 0, unit: 'kg'),
    Product(id: 503, name: 'Rice', quantity: 2, unit: 'pack'),
    Product(id: 504, name: 'दूध', quantity: 2, unit: 'pack', barcode: '000124'),
    Product(id: 505, name: 'Milk', quantity: 2, unit: 'l'),
  ];
  test(
    'Bilingual matches beyond the default picker include unavailable items and list other units last',
    () {
      final matcher = ItemMatcher(catalog);
      for (final word in ['rice', 'Rice', 'rcie', 'chawal', 'चावल']) {
        final match = matcher.find(SpokenItem('id', word, 'kg', 1.5));
        final ids = [for (final p in match.options) p.id];
        expect(ids.take(2), unorderedEquals([501, 502]));
        expect(ids.last, 503);
        expect(match.sure, isNull);
      }
      for (final word in ['milk', '000124', 'doodh']) {
        expect(
          matcher.find(SpokenItem('id', word, 'pack', 2)).options.first.id,
          504,
        );
      }
      expect(
        matcher.find(const SpokenItem('id', 'Rice', 'litre', 1)).sure,
        isNull,
      );
    },
  );

  test('A named bill uses the catalog unit and Hindi product aliases', () {
    Json bill(Object? customer) => {
      'customer_name': customer,
      'items': [
        {'mention': 'aalo', 'quantity': '2', 'unit': 'catalog'},
      ],
    };
    final named = readSpokenItems(bill('Ramesh')).single;
    final potato = Product(id: 123, name: 'आलू', unit: 'kg', quantity: 5);
    expect(named.customerName, 'Ramesh');
    expect(ItemMatcher([potato]).find(named).sure, potato);
    expect(named.exact(potato), isTrue);
    for (final bad in [null, 5, '', 'x' * 81]) {
      expect(() => readSpokenItems(bill(bad)), throwsA(isA<AiInputError>()));
    }
  });
}
