import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/screens/more/calculator_screen.dart';
import 'package:storely/screens/more/website_request_screen.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/screens/store/backup_sheet.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

/// The More page (design "More"): one hero card with the shop and its plan,
/// the My business grid, and no Categories or Low-stock alert rows (they live
/// in Item settings).
void main() {
  final db = DatabaseHelper.instance;
  final cloud = CloudService.instance;
  late CloudState original;

  setUpAll(initTestDatabase);
  setUp(() async {
    original = cloud.state.value;
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('more-page-test.db');
    await db.saveShopName('Sharma General Store');
  });
  tearDown(() async {
    cloud.state.value = original;
    await disposeTestDatabase();
  });

  CloudState signedIn(CloudPlan? plan) => CloudState(
    config: const CloudConfig.api('https://test.invalid'),
    user: const CloudUser(id: 'owner', email: 'owner@test.invalid'),
    membership: CloudMembership.member,
    shopRole: 'owner',
    plan: plan,
  );

  Future<void> mount(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const StoreScreen(),
      ),
    );
    await waitForWidget(tester, find.byKey(const ValueKey('store-hero')));
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  for (final role in ['owner', 'admin', 'staff']) {
    testWidgets('Backup and restore permissions for $role', (tester) async {
      cloud.state.value = signedIn(null).copyWith(shopRole: role);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: BackupSheet())),
      );
      await tester.pumpAndSettle();
      for (final key in ['backup-now', 'restore-backup']) {
        final button = tester.widget<ButtonStyleButton>(
          find.byKey(ValueKey(key)),
        );
        expect(button.enabled, role == 'owner');
      }
      await unmount(tester);
    });
  }

  testWidgets('a free shop sees its cloud usage in the hero', (tester) async {
    cloud.state.value = signedIn(
      const CloudPlan(
        premium: false,
        productLimit: 100,
        billLimit: 500,
        productsUsed: 18,
        billsUsed: 248,
      ),
    );
    await mount(tester);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('store-hero')),
        matching: find.text('Sharma General Store'),
      ),
      findsOneWidget,
    );
    expect(find.text('owner@test.invalid'), findsWidgets);
    expect(find.byKey(const ValueKey('store-free-plan')), findsOneWidget);
    expect(find.byKey(const ValueKey('store-see-premium')), findsOneWidget);
    expect(find.textContaining('18'), findsWidgets);
    expect(find.textContaining('248'), findsWidgets);
    expect(find.byKey(const ValueKey('store-premium')), findsNothing);
    await unmount(tester);
  });

  testWidgets('only a Premium shop shows "Storely Premium · Active"', (
    tester,
  ) async {
    cloud.state.value = signedIn(const CloudPlan(premium: true));
    await mount(tester);
    expect(find.byKey(const ValueKey('store-premium')), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.byKey(const ValueKey('store-free-plan')), findsNothing);
    await unmount(tester);
  });

  testWidgets('an unknown plan is never shown as Premium', (tester) async {
    cloud.state.value = signedIn(null);
    await mount(tester);
    expect(find.byKey(const ValueKey('store-premium')), findsNothing);
    expect(find.byKey(const ValueKey('store-free-plan')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('a GST-registered shop without a GSTIN is told to add it', (
    tester,
  ) async {
    await tester.runAsync(
      () => db.saveShopProfile(
        ShopProfile(name: 'Sharma General Store', gstScheme: GstScheme.regular),
      ),
    );
    await mount(tester);
    expect(find.byKey(const ValueKey('store-gstin-missing')), findsOneWidget);
    expect(find.text('17% complete'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('an unregistered shop gets no GSTIN hint', (tester) async {
    await mount(tester);
    expect(find.byKey(const ValueKey('store-gstin-missing')), findsNothing);
    await unmount(tester);
  });

  testWidgets('a complete shop profile shows no progress', (tester) async {
    await tester.runAsync(() async {
      await db.saveShopProfile(
        ShopProfile(
          name: 'Sharma General Store',
          phone: '9000000001',
          address: 'MG Road',
          city: 'Cuttack',
          businessTypes: const ['retailer'],
          gstScheme: GstScheme.unregistered,
        ),
      );
    });
    await mount(tester);
    // Only the logo is missing.
    expect(find.text('80% complete'), findsOneWidget);
    expect(find.text('Add logo'), findsOneWidget);
    await unmount(tester);

    await tester.runAsync(
      () async => db.saveBillSettings(
        (await db.getBillSettings()).copyWith(
          shopLogoBase64:
              'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
        ),
      ),
    );
    await mount(tester);
    expect(find.byKey(const ValueKey('store-profile-progress')), findsNothing);
    expect(find.byKey(const ValueKey('store-edit-shop')), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('My business has the shop tools and cards', (tester) async {
    await tester.runAsync(
      () => db.saveShopProfile(ShopProfile(name: 'Sharma General Store')),
    );
    await mount(tester);
    for (final key in const [
      'more-whatsapp',
      'more-website',
      'more-staff',
      'more-web',
      'more-refer',
      'more-calculator',
      'more-card-banner',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    // Home already has these.
    expect(find.byKey(const ValueKey('more-bills')), findsNothing);
    expect(find.text('Purchases'), findsNothing);
    expect(find.text('Categories'), findsNothing);

    // The website form starts with the shop's own name.
    await tester.tap(find.byKey(const ValueKey('more-website')));
    await waitForWidget(tester, find.byType(WebsiteRequestScreen));
    await tester.pumpAndSettle();
    expect(find.text('Sharma General Store'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('more-calculator')));
    await waitForWidget(tester, find.byType(CalculatorScreen));
    await tester.binding.handlePopRoute();
    await settleIo(tester);
    await unmount(tester);
  });

  testWidgets('a shop waiting for its bill-number letter still loads More', (
    tester,
  ) async {
    // A restored shop gets its letter on the first sync; until then the
    // preview throws, and More must still load without it.
    await tester.runAsync(() async {
      final sqlite = await db.database;
      await sqlite.insert('cloud_sync_state', {
        'key': 'restored_numbering_id',
        'value': 'pending',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      });
      await expectLater(db.previewNextBillNumber(), throwsStateError);
    });
    cloud.state.value = signedIn(null);
    await mount(tester);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('store-hero')),
        matching: find.text('Sharma General Store'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await unmount(tester);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('My business fits a small phone at text size $scale', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await mount(tester);
      tester.view.physicalSize = const Size(320, 2400);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Business calculator'), findsOneWidget);
      await unmount(tester);
    });
  }
}
