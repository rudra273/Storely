import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> addBillCustomer(WidgetTester tester, String name) async {
  await tapBillKey(tester, 'bill-party-bar');
  await tapBillKey(tester, 'party-add-new');
  await tester.enterText(find.byKey(const ValueKey('party-new-name')), name);
  await tapBillKey(tester, 'party-new-save');
}

Future<void> addBillProduct(WidgetTester tester, String name, int id) async {
  await tester.enterText(
    find.byKey(const ValueKey('checkout-product-search')),
    name,
  );
  await tapBillKey(tester, 'checkout-product-add-$id');
}

Future<void> tapBillKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  final deadline = DateTime.now().add(const Duration(seconds: 10));
  while (finder.evaluate().isEmpty && DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(finder, findsOneWidget);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}
