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
