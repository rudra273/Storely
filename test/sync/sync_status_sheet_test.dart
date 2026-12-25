import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/shop_job.dart';
import 'package:storely/screens/job_gate.dart';
import 'package:storely/screens/shared/sync_status_widgets.dart';
import 'package:storely/services/sync_status.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/test_database.dart';
import '../support/widget_io.dart';

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);
  setUp(resetTestDatabase);
  tearDown(() async {
    db.isJobAllowed = null;
    await resetTestDatabase();
    await SyncStatus.instance.refresh();
  });

  testWidgets('records waiting for a job say whom to ask, at 200% text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.runAsync(() async {
      final sql = await db.database;
      await sql.insert('supplier_payment_queue', {
        'request_key': 'waiting-payment',
        'shop_id': await db.currentShopId(),
        'supplier_uuid': 's',
        'payload': '{}',
        'sync_state': 'pending',
        'command_state': 'ready',
        'created_at': '2026-10-01T10:00:00',
      });
    });
    db.isJobAllowed = ShopJob.usual.contains;
    late BuildContext page;
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Builder(
          builder: (context) {
            page = context;
            return const Scaffold();
          },
        ),
      ),
    );
    final sheet = showSyncStatusSheet(page);
    await settleIo(tester);
    expect(find.text('Supplier payments'), findsOneWidget);
    expect(
      find.textContaining(
        // The starting units of a new shop wait for the same job.
        'Supplier payments, Units: ask the owner to turn on Purchases for you.',
      ),
      findsOneWidget,
    );
    expect(
      syncWaitingText(page.l10n, 1),
      '1 waiting to sync. Ask the owner to turn on Purchases for you.',
    );
    expect(tester.takeException(), isNull);
    Navigator.of(page).pop();
    await tester.pumpAndSettle();
    await sheet;
  });
}
