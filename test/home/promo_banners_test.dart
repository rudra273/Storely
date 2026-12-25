import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/product.dart';
import 'package:storely/screens/home_screen.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/services/home_section_prefs.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

/// Who sees which banner on Home and More, and that they swipe and hide.
void main() {
  final db = DatabaseHelper.instance;
  final cloud = CloudService.instance;
  final prefs = HomeSectionPrefs.instance;
  late CloudState original;

  setUpAll(() async {
    initTestDatabase();
    // The test font is much wider than the phone's; it overflows the pop-up.
    final flutter = Platform.resolvedExecutable.split('/bin/cache/').first;
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold']) {
      final bytes = File(
        '$flutter/bin/cache/artifacts/material_fonts/Roboto-$weight.ttf',
      ).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });
  setUp(() async {
    original = cloud.state.value;
    SharedPreferences.setMockInitialValues({});
    await prefs.load();
    await resetTestDatabase('promo-banners-test.db');
    await db.saveShopName('Sharma General Store');
  });
  tearDown(() async {
    cloud.state.value = original;
    db.isAdminMutationAllowed = null;
    await disposeTestDatabase();
  });

  void signIn(String role, {bool? premium}) => cloud.state.value = CloudState(
    config: const CloudConfig.api('https://test.invalid'),
    user: const CloudUser(id: 'u', email: 'u@test.invalid'),
    membership: CloudMembership.member,
    shopRole: role,
    plan: premium == null ? null : CloudPlan(premium: premium),
  );

  Future<void> mount(WidgetTester tester, Widget screen, String ready) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: screen,
      ),
    );
    await waitForWidget(tester, find.byKey(ValueKey(ready)));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  Finder key(String value) => find.byKey(ValueKey(value));
  Widget home() => HomeScreen(onNavigate: (_) {}, onAddProduct: () {});

  testWidgets('a Free owner swipes to Premium and opens the pop-up', (
    tester,
  ) async {
    signIn('owner', premium: false);
    await mount(tester, home(), 'home-ask-banner');
    expect(tester.getTopLeft(key('home-photo-banner')).dx, 16);
    for (final next in ['home-ask-banner', 'home-premium-banner']) {
      await tester.fling(find.byType(PromoBanners), const Offset(-200, 0), 900);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(key(next)).dx, moreOrLessEquals(16));
      expect(tester.getSize(key(next)).width, moreOrLessEquals(358));
    }
    await tester.tap(key('home-premium-banner'));
    await tester.pumpAndSettle();
    expect(key('premium-promo'), findsOneWidget);
    await unmount(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('all quick actions show at text size $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.runAsync(
        () => db.insertProduct(
          Product(name: 'Rice', quantity: 2, sellingPrice: 50),
        ),
      );
      signIn('owner', premium: true);
      await mount(tester, home(), 'home-ask-banner');
      for (final label in [
        'Invoices',
        'Purchases',
        'Expenses',
        'Day book',
        'Reports',
        'Labels',
        'Add item',
        'Name, price and stock',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      await unmount(tester);

      signIn('staff', premium: true);
      db.isAdminMutationAllowed = () => false;
      await mount(tester, home(), 'home-ask-banner');
      expect(find.text('Invoices'), findsOneWidget);
      expect(find.text('Labels'), findsOneWidget);
      // Staff see the tiles of their jobs; billing alone has none of these.
      for (final hidden in ['Add item', 'Purchases', 'Expenses', 'Reports']) {
        expect(find.text(hidden), findsNothing, reason: hidden);
      }
      expect(find.text('Name, price and stock'), findsNothing);
      await unmount(tester);
    });
  }

  testWidgets('the 3D Biller talks, or stays still without animations', (
    tester,
  ) async {
    Set<String> faces(Iterable<Image> images) => {
      for (final image in images)
        if (image.image case AssetImage(:final assetName)) assetName,
    };
    final biller = find.descendant(
      of: key('home-assist-bar'),
      matching: find.byType(Image),
    );
    Future<Set<String>> watch() async {
      final seen = <String>{};
      for (var i = 0; i < 130; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        seen.addAll(faces(tester.widgetList<Image>(biller)));
      }
      return seen;
    }

    signIn('owner', premium: true);
    await mount(tester, home(), 'home-ask-banner');
    expect(find.text('Speak, I’ll bill'), findsOneWidget);
    expect(tester.getSize(key('home-assist-bar')).height, 56);
    expect(await watch(), hasLength(4));
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    expect(await watch(), {'assets/pictures/biller/open.webp'});
    await unmount(tester);
  });

  testWidgets('Premium, unknown plans and staff see no Premium banner', (
    tester,
  ) async {
    signIn('owner', premium: true);
    await mount(tester, home(), 'home-ask-banner');
    expect(key('home-premium-banner'), findsNothing);
    signIn('owner');
    await tester.pump();
    expect(key('home-premium-banner'), findsNothing);
    await unmount(tester);

    signIn('staff', premium: false);
    db.isAdminMutationAllowed = () => false;
    await mount(tester, home(), 'home-ask-banner');
    expect(key('home-premium-banner'), findsNothing);
    expect(key('home-photo-banner'), findsNothing);
    expect(key('home-ask-banner'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('the staff banner on More is for the owner and can be hidden', (
    tester,
  ) async {
    signIn('admin', premium: true);
    await mount(tester, const StoreScreen(), 'more-staff');
    expect(key('more-staff-banner'), findsNothing);
    await unmount(tester);

    signIn('owner', premium: false);
    await mount(tester, const StoreScreen(), 'more-staff');
    await tester.tap(key('more-staff-banner'));
    await tester.pumpAndSettle();
    expect(key('premium-promo'), findsOneWidget);
    await tester.tapAt(const Offset(195, 5));
    await tester.pumpAndSettle();
    await tester.tap(key('more-staff-banner-dismiss'));
    await tester.pumpAndSettle();
    expect(key('more-staff-banner'), findsNothing);
    await tester.runAsync(prefs.load);
    expect(prefs.staffBannerHidden, isTrue);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(key('more-staff-banner'), findsOneWidget);
    await unmount(tester);
  });
}
