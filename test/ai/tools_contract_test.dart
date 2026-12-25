import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/ai/ai_messages.dart' hide Json;
import 'package:storely/services/ai/ai_tools.dart';
import 'package:storely/services/ai/item_match.dart';

import '../support/ai_contract.dart';
import '../support/ai_shop.dart';
import '../support/test_database.dart';

/// `cases/tools.json` and `cases/matching.json` of the Storely AI contract.
void main() {
  final db = DatabaseHelper.instance;
  final file = aiFixture('cases/tools.json');
  final now = DateTime.parse((file['data'] as Json)['now'] as String);
  late CheckoutScope scope;

  setUpAll(initTestDatabase);
  setUp(() async {
    await resetTestDatabase('ai-contract.db');
    scope = await db.captureCheckoutScope();
    await loadAiShop();
  });
  tearDown(disposeTestDatabase);

  Future<ToolResult> run(Json c, {bool admin = true}) async => (await AiTools(
    db,
    scope,
    admin: admin,
    now: () => now,
  ).run(ToolCall('c1', c['tool'] as String, c['arguments'] as Json))).result;

  test('the phone offers exactly the tools of the contract, by role', () {
    final all = (aiFixture('tools.json')['tools'] as List).cast<Json>();
    for (final agent in ['analyst', 'biller']) {
      for (final admin in [true, false]) {
        expect(AiTools.offered(agent, admin: admin), {
          for (final t in all)
            if ((t['agents'] as List).contains(agent) &&
                (admin || (t['roles'] as List).contains('staff')))
              t['name'],
        }, reason: '$agent admin:$admin');
      }
    }
  });

  for (final c in (file['cases'] as List).cast<Json>()) {
    test('tool ${c['id']}', () async {
      final tool = c['tool'] as String;
      expect(argumentsProblem(tool, c['arguments']), isNull);
      final result = await run(c, admin: c['role'] != 'staff');
      expect(result.isError, isFalse, reason: '${result.result}');
      for (final e in (c['expect'] as Json).entries) {
        expect(result.result[e.key], fieldsOf(e.value), reason: e.key);
      }
      expect(resultProblem(tool, result.result), isNull);
      expect(toolResultProblem(result.json), isNull);
    });
  }

  for (final c in (file['refused'] as List).cast<Json>()) {
    test('refused ${c['id']}', () async {
      final result = await run(c, admin: c['role'] != 'staff');
      expect(result.isError, isTrue);
      expect(toolResultProblem(result.json), isNull);
    });
  }

  test('a search by a staff member never shows cost prices', () async {
    final result = await run({
      'tool': 'search_products',
      'arguments': {'query': 'soap'},
    }, admin: false);
    expect('${result.result}', isNot(contains('cost_price')));
  });

  for (final u
      in (aiFixture('cases/matching.json')['units'] as List).cast<Json>()) {
    test('${u['quantity']} ${u['unit']} sold in ${u['sold_in']}', () {
      final amount = amountIn(
        readAiQuantity(u['quantity'])!,
        u['unit'] as String,
        u['sold_in'] as String,
      );
      expect(aiQuantity(amount.quantity), u['becomes']);
      expect(amount.same, u['same']);
    });
  }

  test('a chat draft has the amount in the unit it is sold in', () {
    final shop = [
      Product(id: 1, name: 'Haldi', sellingPrice: 0.5, quantity: 9, unit: 'g'),
      Product(id: 2, name: 'Jeera', sellingPrice: 40, quantity: 9, unit: 'pkt'),
    ];
    final bill = BillItems.match(
      readSpokenItems({
        'items': [
          for (final name in ['haldi', 'jeera'])
            {'mention': name, 'quantity': '0.2', 'unit': 'kg'},
        ],
      }),
      ItemMatcher(shop),
    );
    expect(bill.lines.keys.single.quantity, 200);
    final done = bill.pick({bill.ask.single: shop[1]});
    expect(done.ask, isEmpty);
    expect([for (final op in done.lines.keys) op.quantity], [200, 1]);
    expect(done.total, 140);
  });

  for (final c in aiCases('matching')) {
    test('matching ${c['id']}', () async {
      final matcher = ItemMatcher(
        await db.listCheckoutProducts(scope, limit: null),
      );
      final item = readSpokenItems({
        'items': [c['item']],
      }).single;
      final match = matcher.find(item);
      expect(
        match.sure != null
            ? 'matched'
            : match.options.isEmpty
            ? 'not_found'
            : 'needs_choice',
        c['status'],
      );
      expect(match.sure?.name, c['product']);
      if (c['options'] case final List<dynamic> options) {
        expect([for (final p in match.options) p.name], options);
      }
    });
  }
}
