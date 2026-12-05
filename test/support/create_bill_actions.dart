import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Finder billKey(String key) => find.byKey(ValueKey(key));

Future<void> pickNewBillParty(
  WidgetTester tester,
  String name,
  Future<void> Function(WidgetTester) settle,
) async {
  await tester.tap(billKey('bill-party-bar'));
  await settle(tester);
  await tester.tap(billKey('party-add-new'));
  await settle(tester);
  await tester.enterText(billKey('party-new-name'), name);
  await tester.tap(billKey('party-new-save'));
  await settle(tester);
}

/// Leaves the item picker (if open) for the bill page, where Bill lives.
Future<void> closeItemPicker(WidgetTester tester) async {
  final back = find.byKey(const ValueKey('checkout-picker-back'));
  if (back.evaluate().isEmpty) return;
  await tester.tap(back);
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}
