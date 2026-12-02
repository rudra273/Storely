import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/screens/store/bill_settings_screen.dart';
import 'package:storely/theme/app_theme.dart';

/// Shared setup for Bill Settings widget tests: a fresh SQLite file per
/// test and the screen opened from a host page (so back can pop it).
class BillSettingsHarness {
  final String dbName;

  BillSettingsHarness(this.dbName);

  DatabaseHelper get db => DatabaseHelper.instance;

  void register() {
    setUpAll(() {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    });
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await db.close();
      DatabaseHelper.databaseFileName = dbName;
      await deleteDatabase(await DatabaseHelper.databasePath());
    });
    tearDown(() async {
      await db.close();
      await deleteDatabase(await DatabaseHelper.databasePath());
      DatabaseHelper.databaseFileName = 'storely.db';
    });
  }

  Future<void> settle(WidgetTester tester, {int rounds = 8}) async {
    for (var n = 0; n < rounds; n++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  /// Opens Bill Settings over a host page with an "open" button.
  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1000, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<bool>(
                    builder: (_) => const BillSettingsScreen(),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    final save = find.byKey(const ValueKey('bill-settings-save'));
    for (var i = 0; i < 40 && save.evaluate().isEmpty; i++) {
      await settle(tester, rounds: 1);
    }
    await settle(tester, rounds: 3);
    expect(save, findsOneWidget);
  }

  /// Scrolls the settings list until [finder] is built and visible.
  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('bill-settings-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.tap(finder);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.byKey(const ValueKey('bill-settings-save')));
    await settle(tester);
    expect(find.byKey(const ValueKey('bill-settings-save')), findsNothing);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await settle(tester, rounds: 3);
  }
}
