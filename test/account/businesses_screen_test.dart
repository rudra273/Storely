import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/onboarding/login_screen.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

/// Store, Businesses: who may add a business, and the sign-in picker.
void main() {
  const active = BusinessEntry(
    shopId: 'a',
    name: 'Main Shop',
    role: 'owner',
    isOwner: true,
    onPhone: true,
    active: true,
  );
  const other = BusinessEntry(
    shopId: 'b',
    name: 'Second Shop',
    role: 'owner',
    isOwner: true,
    onPhone: false,
    active: false,
  );

  Widget app(Widget home) => MaterialApp(
    theme: StorelyTheme.light(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  Future<
    ({
      List<String> added,
      List<String> opened,
      List<String> joined,
      List<String> premium,
    })
  >
  pumpScreen(
    WidgetTester tester,
    AccountPlan? account, {
    bool startWithAdd = false,
  }) async {
    final added = <String>[];
    final opened = <String>[];
    final joined = <String>[];
    final premium = <String>[];
    await tester.pumpWidget(
      app(
        BusinessesScreen(
          startWithAdd: startWithAdd,
          onRequestPremium: () => premium.add('open'),
          actions: BusinessActions(
            load: () async => BusinessOverview(
              businesses: const [active, other],
              invites: const [
                BusinessInvite(shopId: 'c', shopName: 'Uncle', role: 'staff'),
              ],
              account: account,
            ),
            open: (b, progress) async => opened.add(b.shopId),
            add: (name, progress) async => added.add(name),
            join: (invite, progress) async => joined.add(invite.shopId),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (added: added, opened: opened, joined: joined, premium: premium);
  }

  testWidgets('a free account is told Premium is needed', (tester) async {
    final calls = await pumpScreen(
      tester,
      const AccountPlan(premium: false, ownedBusinesses: 1, businessLimit: 5),
    );
    await tester.tap(find.byKey(const ValueKey('businesses-add')));
    await tester.pumpAndSettle();
    expect(find.text('Another business needs Premium'), findsOneWidget);
    expect(find.textContaining('all your businesses'), findsOneWidget);
    expect(find.byKey(const ValueKey('premium-benefits')), findsOneWidget);
    expect(
      find.text('Add staff who sign in on their own phones'),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('businesses-request-premium')),
    );
    await tester.tap(find.byKey(const ValueKey('businesses-request-premium')));
    await tester.pumpAndSettle();
    expect(calls.premium, ['open']);
    expect(calls.added, isEmpty);
  });

  testWidgets('Add business from Store goes straight to adding', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const AccountPlan(premium: false, ownedBusinesses: 1, businessLimit: 5),
      startWithAdd: true,
    );
    expect(find.text('Another business needs Premium'), findsOneWidget);
  });

  testWidgets('My business leaves out Add a business without onAdd', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        Scaffold(
          body: MyBusinessSection(name: 'Main Shop', onOpen: () {}),
        ),
      ),
    );
    expect(find.text('Main Shop'), findsOneWidget);
    expect(find.byKey(const ValueKey('my-business-add')), findsNothing);
  });

  testWidgets('My business shows the open business and both actions', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(
      app(
        Scaffold(
          body: ListView(
            children: [
              MyBusinessSection(
                name: 'Main Shop',
                onOpen: () => taps.add('open'),
                onAdd: () => taps.add('add'),
              ),
              PremiumUpgradeCard(onUpgrade: () => taps.add('upgrade')),
            ],
          ),
        ),
      ),
    );
    expect(find.text('My business'), findsOneWidget);
    expect(find.text('Main Shop'), findsOneWidget);
    expect(find.text('Multiple businesses, up to 5'), findsOneWidget);
    expect(
      find.text('Unlimited cloud sync, no 100 item or 500 bill limit'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('my-business-open')));
    await tester.tap(find.byKey(const ValueKey('my-business-add')));
    await tester.ensureVisible(
      find.byKey(const ValueKey('premium-upgrade-action')),
    );
    await tester.tap(find.byKey(const ValueKey('premium-upgrade-action')));
    expect(taps, ['open', 'add', 'upgrade']);
  });

  testWidgets('a Premium owner under the limit adds a business', (
    tester,
  ) async {
    final calls = await pumpScreen(
      tester,
      const AccountPlan(premium: true, ownedBusinesses: 2, businessLimit: 5),
    );
    expect(find.text('2 of 5 businesses used'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('businesses-add')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '  New Branch ');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(calls.added, ['New Branch']);
  });

  testWidgets('a Premium owner at the limit is told so, without Premium', (
    tester,
  ) async {
    final calls = await pumpScreen(
      tester,
      const AccountPlan(premium: true, ownedBusinesses: 5, businessLimit: 5),
    );
    await tester.tap(find.byKey(const ValueKey('businesses-add')));
    await tester.pumpAndSettle();
    expect(find.text('Business limit reached'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('businesses-request-premium')),
      findsNothing,
    );
    expect(calls.added, isEmpty);
  });

  testWidgets('offline, adding asks for internet', (tester) async {
    final calls = await pumpScreen(tester, null);
    await tester.tap(find.byKey(const ValueKey('businesses-add')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Connect to the internet'), findsOneWidget);
    expect(calls.added, isEmpty);
  });

  testWidgets('opening and joining call through; the open one is marked', (
    tester,
  ) async {
    final calls = await pumpScreen(
      tester,
      const AccountPlan(premium: true, ownedBusinesses: 2, businessLimit: 5),
    );
    expect(find.text('Open'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('businesses-row-a')));
    await tester.pumpAndSettle();
    expect(calls.opened, isEmpty); // already open
    await tester.tap(find.byKey(const ValueKey('businesses-row-b')));
    await tester.pumpAndSettle();
    expect(calls.opened, ['b']);
    // Reloading after a switch must not fail (no error snackbar).
    expect(find.byType(SnackBar), findsNothing);
    await tester.tap(find.byKey(const ValueKey('businesses-invite-c')));
    await tester.pumpAndSettle();
    expect(calls.joined, ['c']);
  });

  group('sign-in picker', () {
    const businesses = [
      CloudBusiness(shopId: 'a', name: 'Main', role: 'owner', isOwner: true),
      CloudBusiness(shopId: 'b', name: 'Friend', role: 'staff', isOwner: false),
    ];

    test('asks only with several businesses and nothing open here', () {
      expect(
        const SignInBusinesses(
          businesses: businesses,
          invites: [],
          activeShopIsMember: false,
          phoneHasData: false,
        ).needsPicker,
        isTrue,
      );
      expect(
        const SignInBusinesses(
          businesses: businesses,
          invites: [],
          activeShopIsMember: true,
          phoneHasData: false,
        ).needsPicker,
        isFalse,
      );
      expect(
        SignInBusinesses(
          businesses: businesses.sublist(0, 1),
          invites: const [],
          activeShopIsMember: false,
          phoneHasData: false,
        ).needsPicker,
        isFalse,
      );
    });

    testWidgets('lists the businesses and opens the one picked', (
      tester,
    ) async {
      final picked = <String>[];
      await tester.pumpWidget(
        app(
          BusinessPicker(
            choices: const SignInBusinesses(
              businesses: businesses,
              invites: [],
              activeShopIsMember: false,
              phoneHasData: false,
            ),
            busy: false,
            error: null,
            onOpen: (b) => picked.add(b.shopId),
            onJoin: (_) {},
          ),
        ),
      );
      expect(find.text('Main'), findsOneWidget);
      expect(find.text('Friend'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('login-pick-b')));
      expect(picked, ['b']);
    });
  });
}
