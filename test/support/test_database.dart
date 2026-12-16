import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';

/// Use from setUpAll. Each suite owns its files, including tests that simulate
/// multiple devices or close and reopen a database to verify persistence.
Future<void> initTestDatabase() async {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
  final directory = await Directory.systemTemp.createTemp('storely-test-');
  addTearDown(() async {
    try {
      await DatabaseHelper.instance.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });
  await databaseFactory.setDatabasesPath(directory.path);
}

/// Close the previous connection before switching files or deleting a database.
Future<void> resetTestDatabase([String? fileName]) async {
  await DatabaseHelper.instance.close();
  if (fileName != null) DatabaseHelper.databaseFileName = fileName;
  await deleteDatabase(await DatabaseHelper.databasePath());
}

Future<void> disposeTestDatabase() async {
  await resetTestDatabase();
  DatabaseHelper.databaseFileName = 'storely.db';
}
