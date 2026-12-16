import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/services/sample_data.dart';

import '../support/test_database.dart';

void main() {
  final db = DatabaseHelper.instance;

  setUpAll(initTestDatabase);

  setUp(() async {
    await resetTestDatabase();
  });

  tearDown(() async {
    await resetTestDatabase();
  });

  test('sample products are ready to bill at their own prices', () async {
    await SampleData.addProducts();
    final products = await db.getAllProducts();
    expect(products, hasLength(SampleData.products.length));
    final rice = products.firstWhere((p) => p.name == 'Rice (1 kg)');
    expect(rice.sellingPrice, 60);
    expect(rice.quantity, 25);
    expect(rice.hsnCode, '1006');
  });
}
