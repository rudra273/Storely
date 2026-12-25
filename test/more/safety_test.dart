import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/party.dart';
import 'package:storely/models/party_settings.dart';
import 'package:storely/screens/parties_screen.dart';
import 'package:storely/screens/products_screen.dart';
import 'package:storely/screens/store/audit_log_screen.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;
  Finder key(String value) => find.byKey(ValueKey(value));

  setUpAll(initTestDatabase);
  setUp(() => resetTestDatabase('safety.db'));
  tearDown(disposeTestDatabase);

  Future<void> mount(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute<void>(builder: (_) => screen)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await settleIo(tester);
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settleIo(tester);
  }

  Future<void> sql(WidgetTester tester, String statement) =>
      tester.runAsync(() async => (await db.database).execute(statement));

  test('Technical errors become plain sentences; the app\'s own stay', () {
    expect(friendlyError(StateError('Log in first.')), 'Log in first.');
    expect(friendlyError(ArgumentError('Enter a name')), 'Enter a name');
    expect(friendlyError(const FormatException('Bad code')), 'Bad code');
    expect(friendlyError(Exception('Plain words')), 'Plain words');
    const generic = 'Something went wrong. Please try again.';
    expect(friendlyError(StateError('No element')), generic);
    expect(friendlyError(RangeError.index(3, [1])), generic);
    expect(friendlyError(const FileSystemException('x', '/data/a')), generic);
    expect(friendlyError(const FormatException('Bad', '{')), generic);
    const network = 'Could not connect. Check your internet and try again.';
    expect(friendlyError(const SocketException('host lookup')), network);
    expect(friendlyError(TimeoutException('slow')), network);
  });

  testWidgets('A party form asks before losing what was typed', (tester) async {
    await mount(tester, const PartyFormScreen());
    await tester.enterText(key('party-name'), 'Gupta');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Gupta'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(key('confirm-loss'));
    await tester.pumpAndSettle();
    expect(find.byType(PartyFormScreen), findsNothing);
    await close(tester);
  });

  testWidgets('An untouched party form closes without a question', (
    tester,
  ) async {
    late Party party;
    await tester.runAsync(() async {
      await db.savePartySettings(
        const PartySettings(
          customFields: [PartyCustomField(id: 'r', name: 'Route')],
        ),
      );
      party = await db.saveParty(
        Party(name: 'Gupta', phone: '9876543210', customFields: {'r': 'East'}),
      );
    });
    await mount(tester, PartyFormScreen(party: party));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(PartyFormScreen), findsNothing);
    await close(tester);
  });

  testWidgets('A custom field goes only after yes', (tester) async {
    await tester.runAsync(
      () => db.savePartySettings(
        const PartySettings(
          customFields: [PartyCustomField(id: 'r', name: 'Route')],
        ),
      ),
    );
    await mount(tester, const PartySettingsScreen());
    await tester.tap(find.byTooltip('Delete Route'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Route'), findsOneWidget);
    await tester.tap(find.byTooltip('Delete Route'));
    await tester.pumpAndSettle();
    await tester.tap(key('confirm-loss'));
    await settleIo(tester);
    await tester.pumpAndSettle();
    expect(find.text('Route'), findsNothing);
    await close(tester);
  });

  for (final (name, table, screen) in [
    ('Parties', 'parties', const PartiesScreen()),
    ('Items', 'products', const ProductsScreen()),
    ('Activity', 'audit_log', const AuditLogScreen()),
  ]) {
    testWidgets('$name offers to try again when it cannot load', (
      tester,
    ) async {
      await sql(tester, 'ALTER TABLE $table RENAME TO kept');
      await mount(tester, screen);
      expect(find.byType(AppErrorState), findsOneWidget);
      expect(find.byType(AppEmptyState), findsNothing);
      await sql(tester, 'ALTER TABLE kept RENAME TO $table');
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await settleIo(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(AppErrorState), findsNothing);
      await close(tester);
    });
  }
}
