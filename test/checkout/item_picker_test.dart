import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/l10n/app_localizations.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/ai/item_picker.dart';
import 'package:storely/services/ai/ai_speaker.dart';
import 'package:storely/services/ai/assist.dart';
import 'package:storely/services/ai/item_match.dart';

void main() {
  final matcher = ItemMatcher([
    Product(
      id: 1,
      name: 'Lux Soap',
      unit: 'pcs',
      sellingPrice: 35,
      quantity: 12,
    ),
    Product(
      id: 2,
      name: 'Lifebuoy Soap',
      unit: 'pcs',
      sellingPrice: 30,
      quantity: 4,
    ),
    Product(
      id: 3,
      name: 'Dettol Soap Pack',
      unit: 'pack',
      sellingPrice: 140,
      quantity: 6,
    ),
    Product(id: 4, name: 'Sugar', unit: 'kg', sellingPrice: 45, quantity: 50),
  ]);
  const soap = AssistAdd('a', 'sabun', 'pc', 2, names: ['soap']);
  const unknown = AssistAdd('b', 'xyzzy', 'catalog', 1);
  final spoken = <MethodCall>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    spoken.clear();
    TestWidgetsFlutterBinding.ensureInitialized();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(AiSpeaker.channel, (call) async {
          spoken.add(call);
          return call.method == 'speak' ? true : null;
        });
    await AiSpeaker.instance.turn(false);
    spoken.clear();
  });

  late Future<Map<AssistAdd, Product>> result;
  Future<void> open(
    WidgetTester tester,
    List<AssistAdd> ask, {
    double scale = 1,
    String locale = 'en',
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                const AiSpeakerButton(),
                const TextField(key: ValueKey('composer')),
                TextButton(
                  onPressed: () {
                    FocusScope.of(context).unfocus();
                    result = chooseItems(context, matcher, ask);
                  },
                  child: const Text('open'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('similar brands are listed and a tap picks one', (tester) async {
    await open(tester, [soap]);
    expect(find.text('Which one?'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Lux Soap'), findsOneWidget);
    expect(find.text('Lifebuoy Soap'), findsOneWidget);
    expect(find.textContaining('Sold in pack, not pc'), findsOneWidget);
    expect(find.text('Sugar'), findsNothing);
    await tester.tap(find.text('Lifebuoy Soap'));
    await tester.pumpAndSettle();
    expect((await result)[soap]!.id, 2);
    expect(spoken.where((c) => c.method == 'speak'), isEmpty);
  });

  testWidgets('closing the popup does not bring the keyboard back', (
    tester,
  ) async {
    await open(tester, const []);
    await tester.showKeyboard(find.byKey(const ValueKey('composer')));
    expect(tester.testTextInput.isVisible, isTrue);
    await open(tester, [soap]);
    await tester.tap(find.text('Lux Soap'));
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);
  });

  testWidgets('an unknown item can be searched, and skipping adds nothing', (
    tester,
  ) async {
    await open(tester, [unknown, soap]);
    expect(find.text('1 of 2'), findsOneWidget);
    expect(find.text('Not in your items by this name'), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('ai-pick-search')), 'su');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sugar'));
    await tester.pumpAndSettle();
    expect(find.text('2 of 2'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ai-pick-skip')));
    await tester.pumpAndSettle();
    expect((await result).keys, [unknown]);
  });

  testWidgets('the speaker talks only after it is switched on', (tester) async {
    await open(tester, const []);
    await tester.tap(find.byKey(const ValueKey('ai-speaker')));
    await tester.pumpAndSettle();
    expect(spoken.last.arguments['text'], 'Spoken replies are on');
    await tester.tap(find.byKey(const ValueKey('ai-speaker')));
    await tester.pumpAndSettle();
    spoken.clear();
    await AiSpeaker.instance.say('hello');
    expect(spoken, isEmpty);
    await AiSpeaker.instance.turn(true);
    await AiSpeaker.instance.say('साबुन');
    expect(spoken.last.arguments['language'], 'hi');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('storely_ai_speaker'), isTrue);
  });

  testWidgets('a chat reply is read only when Listen is tapped', (
    tester,
  ) async {
    final done = Completer<bool>();
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      AiSpeaker.channel,
      (call) async {
        spoken.add(call);
        return call.method == 'speak' ? await done.future : null;
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: AiListenButton(id: 'm1', text: 'Sales are ₹60', language: 'en'),
        ),
      ),
    );
    expect(spoken, isEmpty);
    // The New Bill switch is off; Listen still works.
    expect(AiSpeaker.instance.value, isFalse);
    await tester.tap(find.byTooltip('Listen'));
    await tester.pump();
    expect(spoken.single.arguments['text'], 'Sales are ₹60');
    await tester.tap(find.byTooltip('Stop reading'));
    await tester.pump();
    expect(spoken.last.method, 'stop');
    expect(find.byTooltip('Listen'), findsOneWidget);
    done.complete(true);
  });

  for (final locale in ['en', 'hi']) {
    testWidgets('the popup fits a small phone at 200% text ($locale)', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await open(tester, [soap, unknown], scale: 2, locale: locale);
      expect(tester.takeException(), isNull);
      expect(find.byType(ItemPicker), findsOneWidget);
    });
  }
}
