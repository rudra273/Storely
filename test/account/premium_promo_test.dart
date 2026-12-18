import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/config/premium_prices.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/premium/premium_promo_sheet.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';
import 'package:storely/widgets/storely_nav_bar.dart';

/// The Storely Premium pop-up (design "Storely Premium pop-up", 18 Dec 2026).
void main() {
  final cloud = CloudService.instance;
  final en = lookupAppLocalizations(const Locale('en'));
  late CloudState original;

  // The phone's font (Roboto, from the Flutter SDK), so text wraps as it
  // does on a phone; the test font's square glyphs are far wider.
  var realFont = false;
  setUpAll(() async {
    final root = Platform.environment['FLUTTER_ROOT'];
    if (root == null) return;
    final dir = '$root/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
      final file = File('$dir/Roboto-$weight.ttf');
      if (!file.existsSync()) return;
      final bytes = file.readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
    realFont = true;
  });

  setUp(() => original = cloud.state.value);
  tearDown(() => cloud.state.value = original);

  const freePlan = CloudPlan(
    premium: false,
    productLimit: 100,
    billLimit: 500,
    productsUsed: 100,
    billsUsed: 120,
  );

  /// A 390 dp phone with a button that opens the pop-up; [opened] counts
  /// "Get Premium".
  Future<List<String>> pumpOpener(
    WidgetTester tester,
    PremiumPromoContext promo, {
    String locale = 'en',
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    final opened = <String>[];
    // A fresh app, so a pop-up left open by an earlier case is gone.
    await tester.pumpWidget(const SizedBox());
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 1080 / 390;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: reduceMotion,
          ),
          child: child!,
        ),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                key: const ValueKey('open'),
                onPressed: () => showPremiumPromo(
                  context,
                  promo: promo,
                  onGetPremium: () async => opened.add('request'),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('open')));
    await tester.pumpAndSettle();
    return opened;
  }

  testWidgets(
    'general: no chip, headline, AI strip, band; × is the only close',
    (tester) async {
      await pumpOpener(tester, PremiumPromoContext.general);
      expect(find.byKey(const ValueKey('promo-chip')), findsNothing);
      expect(find.text(en.promoGeneral1), findsOneWidget);
      expect(find.text(en.promoGeneral2), findsOneWidget);
      for (final text in [
        en.promoBenCloud,
        en.promoBenStaff,
        en.promoBenPhones,
        en.promoAiVoice,
        en.promoAiPhoto,
        en.promoAiAsk,
        en.promoWeb,
        en.promoBusinesses,
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(find.byType(StorelyAiMark), findsWidgets);
      // Storely AI is only in the ink band, once; five benefits, cloud first.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('promo-ai-band')),
          matching: find.byType(StorelyAiWordmark),
        ),
        findsOneWidget,
      );
      expect(find.byType(StorelyAiWordmark), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(en.promoBenCloud)).dy,
        lessThan(tester.getTopLeft(find.text(en.promoBusinesses)).dy),
      );
      expect(find.byKey(const ValueKey('promo-later')), findsNothing);
      // No Play billing yet: no "Paid through Google Play" line.
      expect(find.textContaining('Google Play'), findsNothing);
    },
  );

  testWidgets('each context has its chip and headline and fits without '
      'scrolling', (tester) async {
    cloud.state.value = const CloudState(plan: freePlan);
    final cases = <PremiumPromoContext, (String?, String)>{
      PremiumPromoContext.general: (null, en.promoGeneral1),
      PremiumPromoContext.ai: (null, en.promoAi1),
      PremiumPromoContext.items: (en.promoChipItems(100, 100), en.promoItems1),
      PremiumPromoContext.bills: (
        en.promoChipBills(120, 500),
        en.promoBills1(500),
      ),
      PremiumPromoContext.staff: (en.promoChipStaff, en.promoStaff1),
      PremiumPromoContext.phone: (en.promoChipPhone, en.promoPhone1),
      PremiumPromoContext.held: (en.promoChipHeld, en.promoHeld1),
      PremiumPromoContext.businesses: (en.promoBusinesses, en.promoGeneral1),
    };
    for (final MapEntry(key: promo, value: (chip, headline)) in cases.entries) {
      await pumpOpener(tester, promo);
      if (chip != null) {
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('promo-chip')),
            matching: find.text(chip),
          ),
          findsOneWidget,
          reason: promo.name,
        );
      } else {
        expect(
          find.byKey(const ValueKey('promo-chip')),
          findsNothing,
          reason: promo.name,
        );
      }
      expect(find.text(headline), findsOneWidget, reason: promo.name);
      // Compact: fits a 390 × 845 dp phone at 100 % text, no scrolling.
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(const ValueKey('promo-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      if (realFont) {
        expect(scroll.position.maxScrollExtent, 0, reason: promo.name);
        expect(
          tester
              .getRect(find.byKey(const ValueKey('promo-get-premium')))
              .bottom,
          lessThanOrEqualTo(845),
          reason: promo.name,
        );
      }
    }
  });

  testWidgets('also fits a 360 × 780 dp phone (larger display size) at '
      '100 % text', (tester) async {
    if (!realFont) return;
    cloud.state.value = const CloudState(plan: freePlan);
    for (final promo in PremiumPromoContext.values) {
      await pumpOpener(tester, promo);
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 72);
      addTearDown(tester.view.resetPadding);
      await tester.pumpAndSettle();
      final scroll = tester.state<ScrollableState>(
        find.descendant(
          of: find.byKey(const ValueKey('promo-scroll')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scroll.position.maxScrollExtent, 0, reason: promo.name);
    }
  });

  testWidgets('Monthly / Yearly switches the price', (tester) async {
    await pumpOpener(tester, PremiumPromoContext.general);
    expect(find.text('₹199'), findsOneWidget);
    expect(find.text(en.promoPerMonth), findsOneWidget);
    expect(
      find.text(en.promoSave(PremiumPrices.yearlySavingPercent)),
      findsOneWidget,
    );
    expect(PremiumPrices.yearlySavingPercent, 16);
    await tester.ensureVisible(
      find.byKey(const ValueKey('promo-period-yearly')),
    );
    await tester.tap(find.byKey(const ValueKey('promo-period-yearly')));
    await tester.pump();
    expect(find.text('₹1,999'), findsOneWidget);
    expect(find.text(en.promoPerYear), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const ValueKey('promo-period-monthly')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('promo-period-monthly')));
    await tester.pump();
    expect(find.text('₹199'), findsOneWidget);
  });

  testWidgets('Get Premium has focus, closes and opens the request page; '
      '× only closes', (tester) async {
    var opened = await pumpOpener(tester, PremiumPromoContext.general);
    final focused = FocusManager.instance.primaryFocus?.context?.widget;
    expect(
      find.ancestor(
        of: find.byWidget(focused!),
        matching: find.byKey(const ValueKey('promo-get-premium')),
      ),
      findsOneWidget,
    );
    expect(
      tester.getRect(find.byKey(const ValueKey('promo-get-premium'))).bottom,
      lessThanOrEqualTo(845),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('promo-close'))),
      const Size(48, 48),
    );
    await tester.tap(find.byKey(const ValueKey('promo-close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('premium-promo')), findsNothing);
    expect(opened, isEmpty);

    opened = await pumpOpener(tester, PremiumPromoContext.general);
    await tester.tap(find.byKey(const ValueKey('promo-get-premium')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('premium-promo')), findsNothing);
    expect(opened, ['request']);
  });

  testWidgets('the seal does not animate under reduced motion', (tester) async {
    await pumpOpener(tester, PremiumPromoContext.general, reduceMotion: true);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('premium-promo')),
        matching: find.byType(TweenAnimationBuilder<double>),
      ),
      findsNothing,
    );
  });

  test('the Cloud Sync upgrade picks held, then items, then bills', () {
    expect(
      PremiumPromoContext.forCloud(
        const CloudState(plan: freePlan, heldBills: 3),
      ),
      PremiumPromoContext.held,
    );
    expect(
      PremiumPromoContext.forCloud(const CloudState(plan: freePlan)),
      PremiumPromoContext.items,
    );
    expect(
      PremiumPromoContext.forCloud(
        const CloudState(
          plan: CloudPlan(
            premium: false,
            productLimit: 100,
            billLimit: 500,
            productsUsed: 40,
            billsUsed: 500,
          ),
        ),
      ),
      PremiumPromoContext.bills,
    );
    expect(
      PremiumPromoContext.forCloud(const CloudState()),
      PremiumPromoContext.general,
    );
  });

  testWidgets('Speak a bill in the Start a bill sheet opens the AI pop-up', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          bottomNavigationBar: StorelyNavBar(
            currentIndex: 0,
            onTabTap: (_) {},
            onNewBill: () {},
            onStartBill: (_) {},
          ),
        ),
      ),
    );
    await tester.longPress(find.bySemanticsIdentifier('nav_scan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('start-bill-voice')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('premium-promo')), findsOneWidget);
    // No "coming soon" chip: Storely AI launches later.
    expect(find.byKey(const ValueKey('promo-chip')), findsNothing);
    expect(find.text(en.promoAi1), findsOneWidget);
  });

  // 200 % text on a 390 dp phone, as test/app/large_text_test.dart.
  for (final locale in ['en', 'hi']) {
    testWidgets('the pop-up fits at 200 % text ($locale)', (tester) async {
      cloud.state.value = const CloudState(plan: freePlan);
      for (final promo in PremiumPromoContext.values) {
        await pumpOpener(tester, promo, locale: locale, textScale: 2);
        expect(tester.takeException(), isNull, reason: promo.name);
        final yearly = find.byKey(const ValueKey('promo-period-yearly'));
        await tester.ensureVisible(yearly);
        await tester.tap(yearly);
        await tester.pump();
        expect(tester.takeException(), isNull, reason: promo.name);
        // At 200 % it may scroll; Get Premium is reachable and 48 dp+.
        final cta = find.byKey(const ValueKey('promo-get-premium'));
        await tester.ensureVisible(cta);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: promo.name);
        expect(tester.getSize(cta).height, greaterThanOrEqualTo(48));
      }
    });
  }
}
