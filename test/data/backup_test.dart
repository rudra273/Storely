import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:storely/db/account_partitions.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/backup_service.dart';

import '../support/test_database.dart';

void main() {
  final db = DatabaseHelper.instance;
  late Directory work;

  setUpAll(initTestDatabase);

  setUp(() async {
    await resetTestDatabase();
    work = await Directory.systemTemp.createTemp('storely_backup_test');
  });

  tearDown(() async {
    await resetTestDatabase();
    await work.delete(recursive: true);
  });

  test(
    'owner backup excludes delegated shops, their products and sync metadata',
    () async {
      final owner = await db.currentShopId();
      await db.insertProduct(Product(name: 'Mine', mrp: 10, quantity: 2));
      const shop = 'staff-shop';
      await db.addLocalShop(shopId: shop, name: 'Private');
      await db.switchShop(shop);
      await db.insertProduct(
        Product(name: 'Private item', mrp: 90, quantity: 3),
      );
      await db.setDeviceCode(shop, 'Q');
      BackupService.allowedShops = () => {owner};
      addTearDown(() => BackupService.allowedShops = null);
      await expectLater(
        BackupService.createBackupFile(workDir: work),
        throwsA(isA<BackupException>()),
      );
      await db.switchShop(owner);
      final zip = await BackupService.createBackupFile(workDir: work);
      final (info, bytes) = await BackupService.readBackup(
        await zip.readAsBytes(),
        workDir: work,
      );
      expect(info.products, 1);
      expect(await db.hasLocalShop(shop), isTrue);
      await BackupService.restore(bytes, keepDir: work);
      expect(await db.hasLocalShop(shop), isFalse);
      expect(await db.getCloudSyncState('device_code:$shop'), isNull);
      expect(await db.currentShopId(), owner);
    },
  );

  test(
    'staff cleanup retains pending work and counters but clears clean business data',
    () async {
      final id = await db.currentShopId();
      await db.insertProduct(Product(name: 'Pending', mrp: 20, quantity: 2));
      expect(await db.discardStaffCache(id), isFalse);
      final sql = await db.database;
      for (final table in localSyncTrackedTables) {
        await sql.rawUpdate('UPDATE $table SET sync_dirty = 0');
      }
      await db.setDeviceCode(id, 'K');
      await db.setCloudSyncState('credit_note_seq:$id:2026', '5');
      await sql.rawUpdate('UPDATE invoice_series SET next_sequence = 42');
      expect(await db.discardStaffCache(id), isTrue);
      expect(await db.currentShopId(), id);
      expect(await sql.query('products'), isEmpty);
      expect(await db.getCloudSyncState('device_code:$id'), isNull);
      expect(await db.getCloudSyncState('credit_note_seq:$id:2026'), '5');
      expect((await sql.query('invoice_series')).first['next_sequence'], 42);
    },
  );
  test('backup then restore brings the data back', () async {
    await db.insertProduct(Product(name: 'Rice', mrp: 60, quantity: 10));
    await db.insertProduct(Product(name: 'Dal', mrp: 90, quantity: 5));

    final file = await BackupService.createBackupFile(workDir: work);
    final (info, bytes) = await BackupService.readBackup(
      await file.readAsBytes(),
      workDir: work,
    );
    expect(info.products, 2);

    // Data changes after the backup...
    await db.insertProduct(Product(name: 'Sugar', mrp: 45, quantity: 1));
    expect(await db.getAllProducts(), hasLength(3));

    // ...and restore puts the backup's data back, keeping a copy first.
    await BackupService.restore(bytes, keepDir: work);
    final names = (await db.getAllProducts()).map((p) => p.name).toSet();
    expect(names, {'Rice', 'Dal'});
    expect(
      File(p.join(work.path, 'storely_before_restore.db')).existsSync(),
      isTrue,
    );
  });

  test(
    'backup preserves interrupted payment identity and recovers it as unknown',
    () async {
      final sql = await db.database;
      final shop = await db.currentShopId();
      const payload = '{"request_key":"backup-payment","amount":"0.01"}';
      await sql.insert('supplier_payment_queue', {
        'request_key': 'backup-payment',
        'shop_id': shop,
        'supplier_uuid': 'supplier',
        'payload': payload,
        'sync_state': 'pending',
        'created_at': '2026-10-01',
      });
      expect(
        await db.beginSupplierPaymentAttempt('backup-payment', shopId: shop),
        isTrue,
      );
      final file = await BackupService.createBackupFile(workDir: work);
      final (_, bytes) = await BackupService.readBackup(
        await file.readAsBytes(),
        workDir: work,
      );
      await sql.delete('supplier_payment_queue');
      await BackupService.restore(bytes, keepDir: work);
      final restored = (await db.pendingSupplierPayments()).single;
      expect(restored['request_key'], 'backup-payment');
      expect(restored['payload'], payload);
      expect(restored['command_state'], 'unknown');
      expect(restored['attempt_count'], 1);
      expect(restored['last_attempt_at'], isNotNull);
    },
  );

  test(
    'account restores reject other owners and cannot resume copied numbering',
    () async {
      AccountPartitions.enabled = true;
      addTearDown(() async {
        AccountPartitions.enabled = false;
        await disposeTestDatabase();
      });
      final own = AccountPartitions.fileFor('owner');
      await db.reopenAs(own);
      await db.setCloudSyncState('preference_owner', 'owner');
      final shop = await db.currentShopId();
      final origin = await db.localDeviceId();
      await db.setDeviceCode(shop, 'B');
      final file = await BackupService.createBackupFile(workDir: work);
      final (_, bytes) = await BackupService.readBackup(
        await file.readAsBytes(),
        workDir: work,
      );
      await expectLater(
        BackupService.restore(bytes, keepDir: work, owners: {'another-shop'}),
        throwsA(isA<BackupException>()),
      );
      await db.reopenAs(AccountPartitions.fileFor('other'));
      await expectLater(
        BackupService.restore(bytes, keepDir: work),
        throwsA(isA<BackupException>()),
      );
      await db.reopenAs(own);
      await BackupService.restore(bytes, keepDir: work);
      expect(await db.localDeviceId(), origin);
      final numbering = await db.getCloudSyncState('restored_numbering_id');
      expect(numbering, isNotNull);
      await expectLater(db.previewNextBillNumber(), throwsStateError);
      await db.setDeviceCode(shop, 'C');
      expect(await db.previewNextBillNumber(), contains('C'));
      await BackupService.restore(bytes, keepDir: work);
      expect(
        await db.getCloudSyncState('restored_numbering_id'),
        isNot(numbering),
      );
    },
  );

  test('other files are refused', () async {
    expect(
      () => BackupService.readBackup([1, 2, 3, 4], workDir: work),
      throwsA(isA<BackupException>()),
    );
  });
}
