import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:uuid/uuid.dart';

import '../db/account_partitions.dart';
import '../db/database_helper.dart';

/// What a backup file contains, read before restoring it.
class BackupInfo {
  final String shopName;
  final DateTime createdAt;
  final int products;
  final int bills;
  final int parties;

  const BackupInfo({
    required this.shopName,
    required this.createdAt,
    required this.products,
    required this.bills,
    required this.parties,
  });

  Map<String, Object> toJson() => {
    'format': BackupService.format,
    'shop_name': shopName,
    'created_at': createdAt.toIso8601String(),
    'products': products,
    'bills': bills,
    'parties': parties,
  };

  factory BackupInfo.fromJson(Map<String, dynamic> json) => BackupInfo(
    shopName: json['shop_name'] as String? ?? 'Shop',
    createdAt: DateTime.parse(json['created_at'] as String),
    products: json['products'] as int? ?? 0,
    bills: json['bills'] as int? ?? 0,
    parties: json['parties'] as int? ?? 0,
  );
}

class BackupException implements Exception {
  final String message;
  const BackupException(this.message);
  @override
  String toString() => message;
}

/// One-file backup of all shop data: a zip holding a consistent copy of the
/// SQLite database plus a small manifest. Restoring replaces this phone's
/// data, after keeping a copy of what was there.
class BackupService {
  static Set<String> Function()? allowedShops;
  static const format = 'storely-backup-1';
  static const _dbEntry = 'storely.db';
  static const _manifestEntry = 'manifest.json';
  static String _lastBackupKey(String file) => 'last_backup_at:$file';

  /// The database file a backup was shared from in this app session. Lets
  /// "Remove this account's data" go ahead when free-plan records over the
  /// limit would otherwise be lost (docs/mobile-access-architecture.md).
  static String? _savedFile;
  static int _revision = 0;

  static void invalidateShare() {
    _savedFile = null;
    _revision++;
  }

  static Future<void> removeAccountRecovery(String account) async {
    final dir = await getApplicationDocumentsDirectory();
    final copy = File(p.join(dir.path, 'before_restore_$account'));
    if (await copy.exists()) await copy.delete();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_lastBackupKey(account));
  }

  /// True when this account's data was backed up and shared this session.
  static bool get savedThisSession =>
      _savedFile == DatabaseHelper.databaseFileName;

  static Future<DateTime?> lastBackupAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(
      _lastBackupKey(DatabaseHelper.databaseFileName),
    );
    return raw == null ? null : DateTime.tryParse(raw);
  }

  static Future<int> _count(DatabaseExecutor db, String table) async {
    final rows = await db.rawQuery(
      'SELECT COUNT(*) AS n FROM $table WHERE deleted_at IS NULL',
    );
    return (rows.first['n'] as num).toInt();
  }

  /// Builds the backup zip in a temp folder and returns its path.
  static Future<File> createBackupFile({Directory? workDir}) async {
    final owners = allowedShops?.call();
    final helper = DatabaseHelper.instance;
    final account = DatabaseHelper.databaseFileName;
    final db = await helper.database;
    final tmp = workDir ?? await getTemporaryDirectory();
    final snapshot = File(p.join(tmp.path, '${const Uuid().v4()}.db'));
    late final BackupInfo info;
    late final List<int> dbBytes;
    try {
      await db.execute('VACUUM INTO ?', [snapshot.path]);
      final copy = await openDatabase(snapshot.path, singleInstance: false);
      try {
        if (owners != null) {
          if (!owners.contains(await helper.currentShopId()) ||
              account != DatabaseHelper.databaseFileName) {
            throw const BackupException(
              'Only owners can back up their own businesses.',
            );
          }
          await copy.transaction((txn) async {
            for (final row in await txn.query('shops', columns: ['uuid'])) {
              final id = row['uuid'] as String;
              if (!owners.contains(id)) await removeShopRows(txn, id);
            }
          });
          await copy.execute('VACUUM');
        }
        final shop = await helper.getShopProfile();
        info = BackupInfo(
          shopName: shop?.name ?? 'Shop',
          createdAt: DateTime.now(),
          products: await _count(copy, 'products'),
          bills: await _count(copy, 'bills'),
          parties: await _count(copy, 'parties'),
        );
      } finally {
        await copy.close();
      }
      dbBytes = await snapshot.readAsBytes();
    } finally {
      await deleteDatabase(snapshot.path);
    }
    final manifest = utf8.encode(jsonEncode(info.toJson()));
    final archive = Archive()
      ..addFile(ArchiveFile(_dbEntry, dbBytes.length, dbBytes))
      ..addFile(ArchiveFile(_manifestEntry, manifest.length, manifest));
    final zipped = ZipEncoder().encode(archive)!;

    final safeName = info.shopName
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final stamp = DateFormat('yyyy-MM-dd_HHmm').format(info.createdAt);
    final file = File(
      p.join(
        tmp.path,
        'Storely-backup-${safeName.isEmpty ? 'shop' : safeName}-$stamp.zip',
      ),
    );
    await file.writeAsBytes(zipped);
    return file;
  }

  /// Creates a backup and opens the share sheet (Drive, WhatsApp, Files...).
  static Future<void> shareBackup() async {
    final account = DatabaseHelper.databaseFileName;
    final revision = _revision;
    final file = await createBackupFile();
    if (account != DatabaseHelper.databaseFileName) {
      throw const BackupException('The account changed.');
    }
    allowedShops?.call();
    final result = await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/zip')],
        subject: 'Storely backup',
      ),
    );
    if (result.status == ShareResultStatus.success &&
        revision == _revision &&
        account == DatabaseHelper.databaseFileName) {
      _savedFile = account;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _lastBackupKey(account),
        DateTime.now().toIso8601String(),
      );
    }
  }

  /// Reads and checks a backup file. Throws [BackupException] when it is
  /// not a Storely backup or is damaged.
  static Future<(BackupInfo, List<int>)> readBackup(
    List<int> bytes, {
    Directory? workDir,
  }) async {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const BackupException('This is not a Storely backup file.');
    }
    final manifest = archive.findFile(_manifestEntry);
    final dbFile = archive.findFile(_dbEntry);
    if (manifest == null || dbFile == null) {
      throw const BackupException('This is not a Storely backup file.');
    }
    final json =
        jsonDecode(utf8.decode(manifest.content as List<int>))
            as Map<String, dynamic>;
    if (json['format'] != format) {
      throw const BackupException(
        'This backup was made by a newer Storely. Update the app first.',
      );
    }
    final dbBytes = dbFile.content as List<int>;
    // Check the database opens and looks like Storely's before using it.
    final tmp = workDir ?? await getTemporaryDirectory();
    final probe = File(p.join(tmp.path, '${const Uuid().v4()}.db'));
    await probe.writeAsBytes(dbBytes, flush: true);
    try {
      final db = await openDatabase(probe.path, readOnly: true);
      try {
        final check = await db.rawQuery('PRAGMA integrity_check');
        if (check.first.values.first != 'ok') {
          throw const BackupException('This backup file is damaged.');
        }
        await db.rawQuery('SELECT COUNT(*) FROM shops');
        await db.rawQuery('SELECT COUNT(*) FROM bills');
        await _checkAccount(db, owners: allowedShops?.call());
      } finally {
        await db.close();
      }
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException('This backup file is damaged.');
    } finally {
      if (probe.existsSync()) probe.deleteSync();
    }
    return (BackupInfo.fromJson(json), dbBytes);
  }

  static Future<void> _checkAccount(Database db, {Set<String>? owners}) async {
    if (!AccountPartitions.enabled) return;
    if (owners != null) {
      final shops = await db.query(
        'shops',
        columns: ['uuid'],
        where: 'deleted_at IS NULL',
      );
      if (shops.isEmpty || shops.any((row) => !owners.contains(row['uuid']))) {
        throw const BackupException(
          'This file contains a business whose ownership could not be verified. Connect and check your businesses first.',
        );
      }
    }
    final rows = await db.query(
      'cloud_sync_state',
      columns: ['key', 'value'],
      where: "key IN ('preference_owner','account_file')",
    );
    final markers = {for (final row in rows) row['key']: row['value']};
    final owner = markers['preference_owner'];
    final file = markers['account_file'];
    final current = DatabaseHelper.databaseFileName;
    if ((file == null && owner == null) ||
        (file != null && file != current) ||
        (owner != null &&
            (owner is! String ||
                owner.isEmpty ||
                AccountPartitions.fileFor(owner) != current))) {
      throw const BackupException(
        'Cannot verify this backup for the signed-in account. Use a backup saved while signed in to this account.',
      );
    }
  }

  /// Stage on the same filesystem. Preserve the identities in pending requests
  /// but never resume a copied invoice sequence, even on a same-phone restore.
  static Future<void> restore(
    List<int> dbBytes, {
    Directory? keepDir,
    Set<String>? owners,
  }) async {
    final helper = DatabaseHelper.instance;
    final account = DatabaseHelper.databaseFileName;
    final path = await DatabaseHelper.databasePath();
    final docs = keepDir ?? await getApplicationDocumentsDirectory();
    final stage = File('$path.${const Uuid().v4()}.restore');
    try {
      await stage.writeAsBytes(dbBytes, flush: true);
      if (AccountPartitions.enabled) {
        final db = await openDatabase(stage.path, singleInstance: false);
        try {
          await _checkAccount(db, owners: owners);
          await db.transaction((txn) async {
            await txn.delete(
              'cloud_sync_state',
              where: "key GLOB 'device_code:*'",
            );
            await txn.insert('cloud_sync_state', {
              'key': 'restored_numbering_id',
              'value': const Uuid().v4(),
              'updated_at': DateTime.now().toUtc().toIso8601String(),
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          });
        } finally {
          await db.close();
        }
      }
      if (DatabaseHelper.databaseFileName != account) {
        throw const BackupException('The account changed.');
      }
      final keep = File(
        p.join(
          docs.path,
          AccountPartitions.enabled
              ? 'before_restore_$account'
              : 'storely_before_restore.db',
        ),
      );
      if (File(path).existsSync()) {
        final db = await helper.database;
        final copy = '${keep.path}.${const Uuid().v4()}';
        await db.execute('VACUUM INTO ?', [copy]);
        await File(copy).rename(keep.path);
      }
      var swapped = false;
      try {
        await helper.reopenAs(
          account,
          whileClosed: () async {
            await stage.rename(path);
            swapped = true;
            _savedFile = null;
          },
        );
      } catch (_) {
        if (swapped && keep.existsSync()) {
          await helper.reopenAs(
            account,
            whileClosed: () async {
              await keep.copy(path);
            },
          );
        }
        rethrow;
      }
      notifyDatabaseChanged();
    } finally {
      if (stage.existsSync()) await stage.delete();
    }
  }
}
