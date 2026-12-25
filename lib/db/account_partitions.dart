import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

/// One local database file per Storely account on this phone, so one
/// account never sees another's shops (docs/mobile-access-architecture.md).
///
/// The registry lives in SharedPreferences and holds no secrets: which file
/// belongs to which account, the account in use, and "orphan" files whose
/// owner has not signed in here since the phone moved to partitions.
class AccountPartitions {
  AccountPartitions._();

  /// Off in tests unless a test turns it on; `main()` turns it on.
  static bool enabled = false;

  /// The single database every phone had before partitions.
  static const legacyFile = 'storely.db';

  /// Empty database kept open while nobody is signed in, so start-up code
  /// that reads settings never opens an account's data.
  static const lobbyFile = 'storely-lobby.db';

  static const _key = 'storely_account_partitions_v1';

  /// File name for [userId]: a short hash, so no email or id is on disk.
  static String fileFor(String userId) {
    final digest = sha256.convert(utf8.encode('storely:$userId')).toString();
    return 'storely-${digest.substring(0, 20)}.db';
  }

  static Future<PartitionRegistry> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return PartitionRegistry.empty();
    try {
      return PartitionRegistry.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
    } on Object {
      return PartitionRegistry.empty();
    }
  }

  static Future<void> save(PartitionRegistry registry) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(registry.toJson()));
  }

  /// The file to open at start-up, before anyone is known to be signed in:
  /// the account in use, else the pre-partition database (bound to its owner
  /// on the next sign-in), else the empty lobby.
  static Future<String> startupFile() async {
    final registry = await load();
    final active = registry.active;
    if (active != null && registry.accounts[active] != null) {
      return registry.accounts[active]!.file;
    }
    if (await exists(legacyFile)) return legacyFile;
    return lobbyFile;
  }

  static Future<String> pathOf(String file) async =>
      p.join(await getDatabasesPath(), file);

  static Future<bool> exists(String file) async =>
      File(await pathOf(file)).exists();

  static const _suffixes = ['', '-wal', '-shm', '-journal'];

  /// Consult the pinned account before adopting any set-aside database.
  static Future<String?> recordedOwner(String file) async {
    final db = await openDatabase(
      await pathOf(file),
      readOnly: true,
      singleInstance: false,
    );
    try {
      final rows = await db.query(
        'cloud_sync_state',
        columns: ['value'],
        where: 'key = ?',
        whereArgs: ['preference_owner'],
        limit: 1,
      );
      return rows.firstOrNull?['value'] as String?;
    } finally {
      await db.close();
    }
  }

  /// Renames a closed database file with its journal files.
  static Future<void> rename(String from, String to) async {
    for (final suffix in _suffixes) {
      final source = File('${await pathOf(from)}$suffix');
      if (await source.exists()) {
        await source.rename('${await pathOf(to)}$suffix');
      }
    }
  }

  /// Deletes a closed database file with its journal files.
  static Future<void> deleteFile(String file) async {
    for (final suffix in _suffixes) {
      final target = File('${await pathOf(file)}$suffix');
      if (await target.exists()) await target.delete();
    }
  }

  /// "a•••@gmail.com": enough for the owner to recognise, nothing more.
  static String maskEmail(String email) {
    final at = email.indexOf('@');
    if (at <= 0) return '•••';
    return '${email[0]}•••${email.substring(at)}';
  }
}

class PartitionAccount {
  final String file;
  final String email;

  const PartitionAccount({required this.file, required this.email});

  Map<String, dynamic> toJson() => {'file': file, 'email': email};

  factory PartitionAccount.fromJson(Map<String, dynamic> json) =>
      PartitionAccount(
        file: json['file'] as String,
        email: json['email'] as String? ?? '',
      );
}

/// A database whose owner is unknown on this phone (it held a shop another
/// account registered). Kept hidden until an account authorized for all of
/// [shopIds] signs in and claims it.
class OrphanPartition {
  final String file;
  final List<String> shopIds;

  const OrphanPartition({required this.file, required this.shopIds});

  Map<String, dynamic> toJson() => {'file': file, 'shops': shopIds};

  factory OrphanPartition.fromJson(Map<String, dynamic> json) =>
      OrphanPartition(
        file: json['file'] as String,
        shopIds: [
          for (final id in json['shops'] as List? ?? const []) id.toString(),
        ],
      );
}

class PartitionRegistry {
  String? active;
  final Map<String, PartitionAccount> accounts;
  final List<OrphanPartition> orphans;

  PartitionRegistry({
    this.active,
    required this.accounts,
    required this.orphans,
  });

  factory PartitionRegistry.empty() =>
      PartitionRegistry(accounts: {}, orphans: []);

  factory PartitionRegistry.fromJson(Map<String, dynamic> json) =>
      PartitionRegistry(
        active: json['active'] as String?,
        accounts: {
          for (final entry in (json['accounts'] as Map? ?? const {}).entries)
            entry.key.toString(): PartitionAccount.fromJson(
              Map<String, dynamic>.from(entry.value as Map),
            ),
        },
        orphans: [
          for (final row in json['orphans'] as List? ?? const [])
            OrphanPartition.fromJson(Map<String, dynamic>.from(row as Map)),
        ],
      );

  Map<String, dynamic> toJson() => {
    'active': active,
    'accounts': {
      for (final entry in accounts.entries) entry.key: entry.value.toJson(),
    },
    'orphans': [for (final orphan in orphans) orphan.toJson()],
  };
}
