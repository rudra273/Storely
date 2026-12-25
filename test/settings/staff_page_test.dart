import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/screens/store_screen.dart';
import 'package:storely/services/cloud/cloud_backend.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

class _Backend implements CloudBackend {
  final calls = <String>[];
  bool fail = false;

  /// More staff, to fill the table.
  int extra = 0;

  @override
  CloudUser? get currentUser =>
      const CloudUser(id: 'owner', email: 'owner@gmail.com');

  @override
  Future<List<ShopMember>> listMembers(String shopId) async {
    if (fail) throw const FormatException('offline');
    return [
      ShopMember.fromApi(const {
        'user_id': 'a',
        'role': 'admin',
        'email': 'priya@gmail.com',
        'full_name': 'Priya Verma',
        'created_at': '2026-12-12T10:00:00Z',
      }),
      ShopMember.fromApi(const {
        'user_id': 'owner',
        'role': 'owner',
        'email': 'owner@gmail.com',
        'full_name': 'Rakesh',
      }),
      ShopMember.fromApi(const {
        'user_id': 's',
        'role': 'staff',
        'email': 'imran@gmail.com',
        'full_name': null,
        'permissions': ['billing', 'items', 'later'],
        'created_at': '2026-12-18T10:00:00Z',
      }),
      for (var i = 0; i < extra; i++)
        ShopMember.fromApi({
          'user_id': 'x$i',
          'role': 'staff',
          'full_name': 'Person$i Singh',
          'permissions': <String>[],
        }),
    ];
  }

  @override
  Future<List<ShopInvite>> listPendingInvites(String shopId) async => [
    ShopInvite(
      id: 'i1',
      email: 'mohan@gmail.com',
      role: 'staff',
      createdAt: DateTime(2026, 12, 24),
    ),
  ];

  @override
  Future<void> inviteMember(
    String shopId,
    String email,
    String role, {
    Set<ShopJob>? jobs,
  }) async => calls.add('invite $email $role ${ShopJob.names(jobs!)}');

  @override
  Future<void> changeMember(
    String shopId,
    String user, {
    String? role,
    Set<ShopJob>? jobs,
  }) async => calls.add(
    'change $user $role ${jobs == null ? null : ShopJob.names(jobs)}',
  );

  @override
  Future<void> removeMember(String shopId, String user) async =>
      calls.add('remove $user');

  @override
  Future<void> revokeInvite(String shopId, String id) async =>
      calls.add('revoke $id');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  final cloud = CloudService.instance;
  late CloudState original;
  late _Backend backend;

  setUpAll(initTestDatabase);
  setUp(() async {
    original = cloud.state.value;
    SharedPreferences.setMockInitialValues({});
    await resetTestDatabase('staff-page-test.db');
    await DatabaseHelper.instance.saveShopName('Sharma General Store');
    cloud.setBackendForTesting(backend = _Backend());
  });
  tearDown(() async {
    cloud.setBackendForTesting(null);
    cloud.state.value = original;
    await disposeTestDatabase();
  });

  Finder key(String value) => find.byKey(ValueKey(value));

  Future<void> open(
    WidgetTester tester, {
    String role = 'owner',
    Locale locale = const Locale('en'),
    double text = 1,
  }) async {
    cloud.state.value = CloudState(
      config: const CloudConfig.api('https://test.invalid'),
      user: const CloudUser(id: 'owner', email: 'owner@gmail.com'),
      membership: CloudMembership.member,
      shopRole: role,
      plan: const CloudPlan(premium: true),
    );
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(text)),
          child: child!,
        ),
        home: const StoreScreen(),
      ),
    );
    await waitForWidget(tester, key('more-staff'));
    await tapVisible(tester, key('more-staff'));
    await settleIo(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  testWidgets('shows names, roles and who is still to join', (tester) async {
    await open(tester);
    expect(find.text('3 people'), findsOneWidget);
    expect(find.text('1 more waiting to join'), findsOneWidget);
    expect(find.text('Rakesh (you)'), findsOneWidget);
    expect(find.text('Priya Verma'), findsOneWidget);
    // No name on the account: the address stands in for it, once.
    expect(find.text('imran@gmail.com'), findsOneWidget);
    expect(find.text('Staff · sent 24 Dec 2026'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Rakesh (you)')).dy,
      lessThan(tester.getTopLeft(find.text('Priya Verma')).dy),
    );
    await close(tester);
  });

  testWidgets('invites a person for the ticked jobs', (tester) async {
    await open(tester);
    await tester.tap(key('staff-add'));
    await settleIo(tester);
    await tester.enterText(key('staff-email'), 'sunita');
    await tester.tap(key('staff-send'));
    await tester.pump();
    expect(backend.calls, isEmpty);
    await tester.enterText(key('staff-email'), ' Sunita@Gmail.com ');
    await tester.tap(key('staff-job-items'));
    await tester.pump();
    await tester.tap(key('staff-send'));
    await settleIo(tester);
    expect(backend.calls, ['invite sunita@gmail.com staff [billing, items]']);
    expect(find.text('3 people'), findsOneWidget);
    await close(tester);
  });

  testWidgets('one tap changes a job; Allow all ticks every one', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(key('staff-s'));
    await settleIo(tester);
    expect(find.text('Joined 18 Dec 2026'), findsOneWidget);
    expect(find.text('What can imran do?'), findsOneWidget);
    expect(key('staff-save'), findsNothing);
    await tester.tap(key('staff-job-billing'));
    await tester.pump();
    await tester.tap(key('staff-save'));
    await settleIo(tester);
    expect(backend.calls, ['change s null [items]']);

    await tester.tap(key('staff-s'));
    await settleIo(tester);
    await tester.tap(key('staff-allow-all'));
    await tester.pump();
    await tester.tap(key('staff-save'));
    await settleIo(tester);
    expect(
      backend.calls.last,
      'change s null [billing, items, purchases, returns, expenses, reports]',
    );
    await close(tester);
  });

  testWidgets('asks before leaving with ticks not saved', (tester) async {
    await open(tester);
    await tester.tap(key('staff-s'));
    await settleIo(tester);
    await tester.tap(key('staff-job-reports'));
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await settleIo(tester);
    expect(key('confirm-loss'), findsOneWidget);
    await tester.tap(key('confirm-loss'));
    await settleIo(tester);
    expect(key('staff-tab-people'), findsOneWidget);
    expect(backend.calls, isEmpty);
    await close(tester);
  });

  testWidgets('the owner moves people between staff and admin, and removes', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(key('staff-s'));
    await settleIo(tester);
    await tester.tap(key('staff-make-admin'));
    await settleIo(tester);
    expect(backend.calls, isEmpty);
    await tester.tap(key('confirm-loss'));
    await settleIo(tester);
    expect(backend.calls, ['change s admin null']);

    await tester.tap(key('staff-a'));
    await settleIo(tester);
    expect(key('staff-job-billing'), findsNothing);
    await tester.tap(key('staff-make-staff'));
    await settleIo(tester);
    await tester.tap(key('confirm-loss'));
    await settleIo(tester);
    expect(backend.calls.last, 'change a staff [billing]');

    await tester.tap(key('staff-a'));
    await settleIo(tester);
    await tester.tap(key('staff-remove'));
    await settleIo(tester);
    expect(find.text('Remove Priya Verma?'), findsOneWidget);
    await tester.tap(key('confirm-loss'));
    await settleIo(tester);
    expect(backend.calls.last, 'remove a');
    await close(tester);
  });

  testWidgets('an admin adds staff for billing only and changes nobody', (
    tester,
  ) async {
    await open(tester, role: 'admin');
    await tester.tap(key('staff-s'));
    await settleIo(tester);
    expect(key('staff-remove'), findsNothing);
    await tester.tap(key('staff-add'));
    await settleIo(tester);
    expect(key('staff-job-billing'), findsOneWidget);
    expect(key('staff-job-items'), findsNothing);
    expect(key('staff-allow-all'), findsNothing);
    await tester.tap(key('staff-job-billing'));
    await tester.enterText(key('staff-email'), 'new@gmail.com');
    await tester.pump();
    await tester.tap(key('staff-send'));
    await settleIo(tester);
    expect(backend.calls, ['invite new@gmail.com staff [billing]']);
    await close(tester);
  });

  testWidgets('Who can do what: a column each, and a tap opens the person', (
    tester,
  ) async {
    backend.extra = 6;
    await open(tester);
    await tester.tap(key('staff-tab-jobs'));
    await tester.pump();
    expect(key('staff-column-a'), findsOneWidget);
    expect(key('staff-column-owner'), findsNothing);
    expect(find.text('The owner can do everything.'), findsOneWidget);
    Finder ticks(String user) => find.descendant(
      of: key('staff-column-$user'),
      matching: find.byIcon(Icons.check_rounded),
    );
    expect(ticks('a'), findsNWidgets(6));
    expect(ticks('s'), findsNWidgets(2));
    expect(ticks('x0'), findsNothing);
    // The people scroll; the job names stay.
    final job = tester.getTopLeft(find.text('Items and stock'));
    final person = tester.getTopLeft(key('staff-column-a')).dx;
    await tester.drag(key('staff-jobs-scroll'), const Offset(-150, 0));
    await tester.pump();
    expect(tester.getTopLeft(key('staff-column-a')).dx, lessThan(person));
    expect(tester.getTopLeft(find.text('Items and stock')), job);
    await tester.drag(key('staff-jobs-scroll'), const Offset(300, 0));
    await tester.pumpAndSettle();
    await tester.tap(key('staff-column-s'));
    await settleIo(tester);
    expect(key('staff-job-billing'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a failed load offers Retry, not an empty list', (tester) async {
    backend.fail = true;
    await open(tester);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('No staff yet'), findsNothing);
    backend.fail = false;
    await tester.tap(find.text('Retry'));
    await settleIo(tester);
    expect(find.text('3 people'), findsOneWidget);
    await close(tester);
  });

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('fits at 200% text in $locale', (tester) async {
      await open(tester, locale: locale, text: 2);
      expect(tester.takeException(), isNull);
      await tapVisible(tester, key('staff-s'));
      await settleIo(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(BackButton));
      await settleIo(tester);
      await tapVisible(tester, key('staff-add'));
      await settleIo(tester);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(BackButton));
      await settleIo(tester);
      await tapVisible(tester, key('staff-tab-jobs'));
      await settleIo(tester);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  }
}
