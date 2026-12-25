import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/purchase_document.dart';
import 'package:storely/screens/purchases/purchase_return_sheet.dart';
import 'package:storely/theme/app_theme.dart';

final _purchase = PurchaseDocument.fromJson({
  'uuid': 'p1',
  'purchase_date': '2026-10-12',
  'created_at': '2026-10-12T10:00:00',
  'subtotal': '100.00',
  'items': [
    {
      'uuid': 'l1',
      'movement_uuid': 'm1',
      'product_uuid': 'x',
      'product_name': 'Rice',
      'unit_name': 'kg',
      'quantity': '10',
      'unit_cost': '10',
      'amount': '100.00',
    },
  ],
});

Map<String, dynamic> _reply({
  String total = '20.60',
  String discount = '3.00',
  String refund = '0.00',
}) => {
  'subtotal': '20.00',
  'tax_amount': '3.60',
  'discount_amount': discount,
  'total': total,
  'payable_credit': '0.00',
  'refund_amount': refund,
  'items': <Object>[],
};

void main() {
  late List<Map<String, Object?>> asked;
  late List<Completer<Map<String, dynamic>>> replies;
  Map<String, Object?>? saved;

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> open(
    WidgetTester tester, {
    double scale = 1,
    String locale = 'en',
  }) async {
    asked = [];
    replies = [];
    saved = null;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        locale: Locale(locale),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              saved = await showModalBottomSheet<Map<String, Object?>>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => PurchaseReturnSheet(
                  purchase: _purchase,
                  preview: (uuid, payload) {
                    expect(uuid, 'p1');
                    asked.add(payload);
                    replies.add(Completer());
                    return replies.last.future;
                  },
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String field, String text) async {
    await tester.enterText(key(field), text);
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Record return'));
    await tester.tap(find.text('Record return'));
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('shows only the figures of the last answer asked for', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 'return-qty-l1', '1');
    await type(tester, 'return-qty-l1', '2');
    expect(asked, hasLength(2));
    expect(asked.last.containsKey('tax_amount'), isFalse);
    expect(find.text('Working out the total…'), findsOneWidget);

    replies[1].complete(_reply());
    await tester.pump();
    replies[0].complete(_reply(total: '999.00'));
    await tester.pump();
    expect(find.text('₹20.60'), findsOneWidget);
    expect(find.text('₹3.60'), findsOneWidget);
    expect(find.text('-₹3.00'), findsOneWidget);
    expect(find.text('₹999.00'), findsNothing);
    // Nothing comes back in money, so no method is asked for.
    expect(find.text('Refund method'), findsNothing);

    await tester.enterText(key('return-reason'), 'Damaged');
    await save(tester);
    await tester.pumpAndSettle();
    expect(saved!['items'], [
      {'purchase_item_uuid': 'l1', 'quantity': '2'},
    ]);
    expect(saved!['refund_method'], isNull);
    expect(saved!.containsKey('tax_amount'), isFalse);
  });

  testWidgets('a typed GST is sent, and a refund asks how it came', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 'return-qty-l1', '2');
    replies.last.complete(_reply());
    await tester.pump();
    await tester.enterText(key('return-tax'), '1.50');
    await tester.pump();
    // The old answer is for other input: nothing to save yet.
    expect(find.text('₹20.60'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Record return'),
          )
          .onPressed,
      isNull,
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(asked.last['tax_amount'], '1.50');
    replies.last.complete(_reply(discount: '0.00', refund: '20.60'));
    await tester.pump();
    expect(find.text('Discount and round-off'), findsNothing);
    expect(find.text('Refund method'), findsOneWidget);
    await tester.enterText(key('return-reason'), 'Damaged');
    await save(tester);
    await tester.pumpAndSettle();
    expect(saved!['tax_amount'], '1.50');
    expect(saved!['refund_method'], 'cash');
  });

  testWidgets('a failed answer can be asked for again', (tester) async {
    await open(tester);
    await type(tester, 'return-qty-l1', '2');
    replies.last.completeError(StateError('No internet'));
    await tester.pump();
    expect(find.textContaining('No internet'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(asked, hasLength(2));
    replies.last.complete(_reply());
    await tester.pump();
    expect(find.text('₹20.60'), findsOneWidget);
  });

  testWidgets('too many or no goods are refused before asking', (tester) async {
    await open(tester);
    await tester.enterText(key('return-reason'), 'Damaged');
    await save(tester);
    expect(
      find.text('Enter a return quantity for at least one item.'),
      findsOneWidget,
    );
    await type(tester, 'return-qty-l1', '11');
    await save(tester);
    expect(find.text('Return qty for Rice exceeds 10.'), findsOneWidget);
    expect(asked, isEmpty);
  });

  for (final locale in ['en', 'hi']) {
    testWidgets('fits at 200% text ($locale)', (tester) async {
      await open(tester, scale: 2, locale: locale);
      await type(tester, 'return-qty-l1', '2');
      replies.last.complete(_reply(refund: '20.60'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
