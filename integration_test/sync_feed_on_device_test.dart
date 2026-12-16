// Run only with a disposable premium fixture and an isolated Android package.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:sqflite/sqflite.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/models/product.dart';
import 'package:storely/services/api/api_client.dart';
import 'package:storely/services/api/api_sync_backend.dart';
import 'package:storely/services/api/http_client_factory.dart';
import 'package:storely/services/api/token_store.dart';
import 'package:storely/services/sync/cloud_sync_engine.dart';
import 'package:uuid/uuid.dart';

class _Network extends http.BaseClient {
  final inner = createApiHttpClient();
  bool offline = false;
  bool loseReceipt = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (offline) throw http.ClientException('offline');
    final response = await inner.send(request);
    if (loseReceipt && request.url.path.endsWith('/sync/edits')) {
      expect(response.statusCode, 200);
      await response.stream.drain<void>();
      loseReceipt = false;
      throw http.ClientException('lost receipt');
    }
    return response;
  }

  @override
  void close() => inner.close();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Android recovers offline edits, lost receipts and concurrent catalog writes',
    (tester) async {
      const shop = String.fromEnvironment('NATIVE_TEST_SHOP');
      const email = String.fromEnvironment('NATIVE_TEST_EMAIL');
      const password = String.fromEnvironment('NATIVE_TEST_PASSWORD');
      expect(email, startsWith('first-invoice-'));
      expect(shop, isNotEmpty);
      final db = DatabaseHelper.instance;
      final previous = DatabaseHelper.databaseFileName;
      await db.close();
      DatabaseHelper.databaseFileName = 'feed-${const Uuid().v4()}.db';
      final path = await DatabaseHelper.databasePath();
      final suffix = const Uuid().v4();
      final network = _Network();
      ApiClient client(http.Client transport) => ApiClient(
        baseUrl: Uri.parse(const String.fromEnvironment('STORELY_API_URL')),
        httpClient: transport,
        tokens: MemoryTokenStore(),
      );
      final phone = client(network);
      final other = client(createApiHttpClient());
      try {
        final owner = (await phone.login(email, password)).user!.id;
        await other.login(email, password);
        await db.adoptCloudShopId(shop);
        await db.bindCloudUserData(owner);
        Future<CloudSyncResult> sync() => CloudSyncEngine(
          backend: ApiSyncBackend(phone),
          database: db,
          pageSize: 1,
          isUserDataScopeCurrent: () => phone.user?.id == owner,
        ).sync(firstSyncMode: FirstSyncMode.uploadExisting);
        expect((await sync()).conflicts, isEmpty);
        network.offline = true;
        final id = await db.insertProduct(
          Product(
            name: 'Offline $suffix',
            sellingPrice: 10,
            purchasePrice: 5,
            quantity: 7,
          ),
        );
        await expectLater(sync(), throwsA(isA<http.ClientException>()));
        await db.close();
        expect((await db.pendingSyncCounts())['products'], 1);
        network.offline = false;
        network.loseReceipt = true;
        await expectLater(sync(), throwsA(isA<http.ClientException>()));
        expect(network.loseReceipt, isFalse);
        await db.close();
        expect((await db.pendingSyncCounts())['products'], 1);
        expect((await sync()).conflicts, isEmpty);
        expect((await db.pendingSyncCounts())['products'], isNull);
        final item = (await db.getProductById(id))!;
        final route = '/v1/shops/$shop/products/${item.uuid}';
        expect(
          (await other.getJson(route))['product']['name'],
          'Offline $suffix',
        );
        final socket = await phone.openChangeSocket(shop, owner);
        final events = StreamIterator(socket);
        Future<int> nextRevision() async {
          expect(
            await events.moveNext().timeout(const Duration(seconds: 10)),
            isTrue,
          );
          return jsonDecode(events.current as String)['revision'] as int;
        }

        try {
          final head = await nextRevision();
          await db.updateProduct(item.copyWith(name: 'My change $suffix'));
          await other.patchJson(route, {'name': 'Other change $suffix'});
          expect(await nextRevision(), greaterThan(head));
        } finally {
          await socket.close();
          await events.cancel();
        }
        final conflicts = (await sync()).conflicts;
        expect(conflicts.single.key, item.uuid);
        expect((await db.getProductById(id))!.name, 'My change $suffix');
        expect(
          (await other.getJson(route))['product']['name'],
          'Other change $suffix',
        );
        await CloudSyncEngine.useCloudCopy(db, conflicts.single);
        expect((await sync()).conflicts, isEmpty);
        expect((await db.getProductById(id))!.name, 'Other change $suffix');
        expect((await db.getProductById(id))!.quantity, 7);
        expect((await db.pendingSyncCounts())['products'], isNull);
      } finally {
        phone.dispose();
        other.dispose();
        await db.close();
        await deleteDatabase(path);
        DatabaseHelper.databaseFileName = previous;
      }
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
