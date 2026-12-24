import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/onboarding/account_check_screen.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

/// The account screens (design "Account: switch, sign out, remove data";
/// copy ids from docs/account-switching-plan.md §5): More → Account, R1,
/// S6 and S7.
void main() {
  final db = DatabaseHelper.instance;
  final cloud = CloudService.instance;
  final en = lookupAppLocalizations(const Locale('en'));
  late CloudState original;

  setUpAll(initTestDatabase);
  setUp(() async {
    original = cloud.state.value;
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('account-screens-test.db');
    await db.saveShopName('Ganesh Kirana');
  });
  tearDown(() async {
    cloud.state.value = original;
    await disposeTestDatabase();
  });

  CloudState signedIn({bool ownedElsewhere = false, DateTime? lastSyncedAt}) =>
      CloudState(
        config: const CloudConfig.api('https://test.invalid'),
        user: const CloudUser(id: 'u1', email: 'rakesh@test.invalid'),
        membership: CloudMembership.member,
        shopRole: 'owner',
        lastSyncedAt: lastSyncedAt,
        shopOwnedElsewhere: ownedElsewhere,
        ownedElsewhereShopName: ownedElsewhere ? 'Ganesh Kirana' : null,
      );

  Future<void> pump(
    WidgetTester tester,
    Widget home, {
    double textScale = 1,
    Size size = const Size(1000, 2400),
    double ratio = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = ratio;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: home,
      ),
    );
    await settleIo(tester);
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  Future<void> openAccount(WidgetTester tester) async {
    final row = find.byKey(const ValueKey('store-account'));
    await waitForWidget(tester, row);
    await tester.ensureVisible(row);
    await tester.pump();
  }

  Future<void> openAccountPage(WidgetTester tester) async {
    await openAccount(tester);
    await tester.tap(find.byKey(const ValueKey('store-account')));
    await waitForWidget(tester, find.byKey(const ValueKey('account-sign-out')));
    await tester.pumpAndSettle();
  }

  testWidgets('Account is the first Settings row and its page has the name, '
      'sync, Log out, Remove and Delete', (tester) async {
    cloud.state.value = signedIn(lastSyncedAt: DateTime(2026, 12, 17, 10, 59));
    await pump(tester, const StoreScreen());
    await openAccount(tester);
    final account = tester
        .getTopLeft(find.byKey(const ValueKey('store-account')))
        .dy;
    expect(
      account,
      greaterThan(tester.getTopLeft(find.text(en.storeGroupSettings)).dy),
    );
    expect(
      account,
      lessThan(
        tester.getTopLeft(find.byKey(const ValueKey('store-app-settings'))).dy,
      ),
    );
    expect(find.text('rakesh@test.invalid'), findsOneWidget);
    expect(find.textContaining('Synced'), findsOneWidget);
    expect(find.byKey(const ValueKey('store-language')), findsNothing);

    await openAccountPage(tester);
    for (final key in const [
      'account-name',
      'cloud-sync-status',
      'account-sign-out',
      'account-remove',
      'delete-account',
    ]) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    expect(find.text('Switch account'), findsNothing);
    expect(find.text(en.accNameHint), findsOneWidget);
    // "Sync failed" is never shown for a shop owned elsewhere.
    expect(find.text(en.storeSyncFailedShort), findsNothing);

    // The name appears here and greets the owner on More.
    cloud.accountName.value = 'Rakesh Sharma';
    addTearDown(() => cloud.accountName.value = null);
    await tester.pumpAndSettle();
    expect(find.text('Rakesh Sharma'), findsWidgets);

    // Logging out closes the page.
    cloud.state.value = const CloudState();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('account-sign-out')), findsNothing);
    cloud.state.value = signedIn();
    await settleIo(tester);
    await waitForWidget(tester, find.text(en.moreHi('Rakesh')));
    await unmount(tester);
  });

  testWidgets('a name that could not be saved stays in the box with the '
      'reason', (tester) async {
    cloud.state.value = signedIn();
    await pump(tester, const StoreScreen());
    await openAccountPage(tester);
    await tester.tap(find.byKey(const ValueKey('account-name')));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('account-name-field'));
    await tester.enterText(field, 'Rakesh');
    await tester.tap(find.byKey(const ValueKey('account-name-save')));
    await tester.pumpAndSettle();
    expect(field, findsOneWidget);
    expect(tester.widget<TextField>(field).decoration!.errorText, isNotEmpty);
    expect(cloud.accountName.value, isNull);
    await unmount(tester);
  });

  testWidgets('signed out, Account offers only sign-in', (tester) async {
    cloud.state.value = const CloudState();
    await pump(tester, const StoreScreen());
    await openAccount(tester);
    expect(find.text(en.storeSignIn), findsOneWidget);
    expect(find.byKey(const ValueKey('account-switch')), findsNothing);
    expect(find.byKey(const ValueKey('account-remove')), findsNothing);
    await unmount(tester);
  });

  testWidgets('a shop owned elsewhere says so (R1-row) and opens R1, which '
      'never names the owner', (tester) async {
    cloud.state.value = signedIn(ownedElsewhere: true);
    await pump(tester, const StoreScreen());
    await openAccount(tester);
    expect(find.text(en.shopOwnedElsewhereRow), findsOneWidget);
    expect(find.text(en.storeSyncFailedShort), findsNothing);

    await openAccountPage(tester);
    await tester.tap(find.byKey(const ValueKey('cloud-owned-elsewhere')));
    await waitForWidget(tester, find.byType(ShopOwnedElsewhereScreen));
    expect(find.text(en.shopOwnedElsewhereTitle), findsOneWidget);
    expect(
      find.text(en.accR1Body('Ganesh Kirana', 'rakesh@test.invalid')),
      findsOneWidget,
    );
    expect(find.text(en.accR1Safe), findsOneWidget);
    expect(find.text(en.accR1Paused), findsOneWidget);
    for (final key in const ['r1-new-shop', 'r1-owner', 'r1-backup']) {
      expect(find.byKey(ValueKey(key)), findsOneWidget, reason: key);
    }
    await unmount(tester);
  });

  testWidgets('S7: connect once shows who is signed in and no shop data', (
    tester,
  ) async {
    cloud.state.value = const CloudState(
      config: CloudConfig.api('https://test.invalid'),
      user: CloudUser(id: 'u1', email: 'rakesh@test.invalid'),
      accountCheckPending: true,
    );
    await pump(tester, const AccountCheckScreen());
    expect(find.text(en.accS7Title), findsOneWidget);
    expect(find.text(en.accS7Body), findsOneWidget);
    expect(find.text(en.accSignedInAs('rakesh@test.invalid')), findsOneWidget);
    expect(find.byKey(const ValueKey('account-check-retry')), findsOneWidget);
    expect(find.byKey(const ValueKey('account-check-other')), findsOneWidget);
    expect(find.textContaining('Ganesh Kirana'), findsNothing);
    await unmount(tester);
  });

  testWidgets('S6: use this phone\'s shop shows its name and counts', (
    tester,
  ) async {
    cloud.state.value = const CloudState(
      config: CloudConfig.api('https://test.invalid'),
      user: CloudUser(id: 'u1', email: 'rakesh@test.invalid'),
      legacyChoice: LegacyShopSummary(
        shopName: 'Ganesh Kirana',
        items: 64,
        bills: 210,
      ),
    );
    await pump(tester, const AccountCheckScreen());
    expect(find.text(en.legacyShopTitle), findsOneWidget);
    expect(find.textContaining(en.accS6Made), findsOneWidget);
    expect(find.textContaining('64'), findsWidgets);
    expect(find.text(en.accS6Foot('Ganesh Kirana')), findsOneWidget);
    expect(find.byKey(const ValueKey('legacy-use')), findsOneWidget);
    expect(find.byKey(const ValueKey('legacy-fresh')), findsOneWidget);
    await unmount(tester);
  });

  // 200 % text on a 390 dp phone, as test/app/large_text_test.dart.
  for (final hindi in [false, true]) {
    final locale = hindi ? 'hi' : 'en';
    testWidgets('account screens fit at 200 % text ($locale)', (tester) async {
      Future<void> check(Widget home) async {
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
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: home,
          ),
        );
        await settleIo(tester);
        expect(tester.takeException(), isNull);
      }

      cloud.state.value = signedIn(ownedElsewhere: true);
      await check(const StoreScreen());
      final row = find.byKey(const ValueKey('store-account'));
      await tester.scrollUntilVisible(
        row,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await waitForWidget(tester, find.byKey(const ValueKey('account-name')));
      final delete = find.byKey(const ValueKey('delete-account'));
      await tester.scrollUntilVisible(
        delete,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await check(const ShopOwnedElsewhereScreen());
      cloud.state.value = const CloudState(
        config: CloudConfig.api('https://test.invalid'),
        user: CloudUser(id: 'u1', email: 'rakesh@test.invalid'),
        accountCheckPending: true,
      );
      await check(const AccountCheckScreen());
      cloud.state.value = const CloudState(
        config: CloudConfig.api('https://test.invalid'),
        user: CloudUser(id: 'u1', email: 'rakesh@test.invalid'),
        legacyChoice: LegacyShopSummary(
          shopName: 'Shree Ganesh General and Kirana Store',
          items: 64,
          bills: 210,
        ),
      );
      await check(const AccountCheckScreen());
      await unmount(tester);
    });
  }
}
