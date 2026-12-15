import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/product.dart';
import 'package:storely/models/shop_profile.dart';
import 'package:storely/screens/premium_request_screen.dart';
import 'package:storely/services/cloud/premium_request_service.dart';
import 'package:storely/services/cloud_service.dart';
import 'package:storely/theme/app_theme.dart';
import 'support/full_shop_fixture.dart';

const run = String.fromEnvironment('PREMIUM_DEVICE_RUN');
const mail = String.fromEnvironment('STORELY_MAIL_URL');
const password = 'Correct-Horse-Battery-Staple-42';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'signed-in Premium request → approval → Premium plan → clean restore',
    (tester) async {
      expect(run, isNotEmpty);
      final prefs = await SharedPreferences.getInstance();
      final originalPrefs = {
        for (final key in prefs.getKeys()) key: prefs.get(key),
      };
      const secure = FlutterSecureStorage();
      final oldRefresh = await secure.read(key: 'storely_api_refresh_token');
      final oldFile = DatabaseHelper.databaseFileName;
      final service = CloudService.instance;
      await DatabaseHelper.instance.close();
      DatabaseHelper.databaseFileName = 'premium_emulator_$run.db';
      await prefs.remove('storely_cloud_backend_mode');
      await prefs.remove('storely_api_last_user');
      await secure.delete(key: 'storely_api_refresh_token');
      try {
        final db = DatabaseHelper.instance;
        await db.saveShopProfile(
          ShopProfile(
            name: 'Emulator Premium $run',
            phone: '+919123456789',
            address: 'Local profile address',
          ),
        );
        await db.insertProduct(
          Product(
            name: 'Offline Rice',
            sellingPrice: 118,
            purchasePrice: 100,
            quantity: 10,
          ),
        );
        await service.initialize();
        await populateFullShop();
        final shopId = await db.currentShopId();

        // Everyone signs in first; the open business syncs on the free plan.
        await service.useStorelyCloud();
        final email = 'premium-$run@example.com';
        await service.signUp(email, password, syncAfterAuth: false);
        String? code;
        for (var i = 0; i < 60; i++) {
          final search =
              jsonDecode(
                    (await http.get(
                      Uri.parse('$mail/api/v1/search?query=to:$email'),
                    )).body,
                  )
                  as Map;
          final messages = search['messages'] as List;
          if (messages.isNotEmpty) {
            final message =
                jsonDecode(
                      (await http.get(
                        Uri.parse(
                          '$mail/api/v1/message/${messages.first['ID']}',
                        ),
                      )).body,
                    )
                    as Map;
            code = RegExp(
              r'\b(\d{6})\b',
            ).firstMatch(message['Text'] as String)?.group(1);
            if (code != null) break;
          }
          await Future<void>.delayed(const Duration(milliseconds: 300));
        }
        expect(code, isNotNull);
        await service.verifyEmail(email, code!);
        await service.signIn(email, password, syncAfterAuth: false);
        await service.registerShop();
        if (service.state.value.firstSyncChoicePending) {
          await service.chooseFirstSync(FirstSyncMode.uploadExisting);
        }
        await service.syncNow(reason: 'premium on-device test');
        expect(await db.currentShopId(), shopId);

        // Request Premium on the screen, for the open business.
        await tester.pumpWidget(
          MaterialApp(
            theme: StorelyTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const PremiumRequestScreen(),
          ),
        );
        for (var i = 0; i < 50; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await tester.pump();
        }
        expect(find.textContaining(shopId), findsNothing); // no shop code
        await tester.enterText(
          find.byKey(const ValueKey('premium-request-contact')),
          'Emulator Owner',
        );
        await tester.enterText(
          find.byKey(const ValueKey('premium-request-phone')),
          '+919876543210',
        );
        final consent = find.byKey(const ValueKey('premium-request-consent'));
        await tester.ensureVisible(consent);
        await tester.tap(consent);
        await tester.pump();
        final send = find.byKey(const ValueKey('premium-request-send'));
        await tester.ensureVisible(send);
        await tester.tap(send);
        PremiumRequest? request;
        for (var i = 0; i < 100; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await tester.pump();
          if (find
              .byKey(const ValueKey('premium-request-status'))
              .evaluate()
              .isNotEmpty) {
            break;
          }
        }
        expect(
          find.byKey(const ValueKey('premium-request-status')),
          findsOneWidget,
        );

        // The local review fixture approves it; approval grants Premium.
        for (var i = 0; i < 120; i++) {
          request = await PremiumRequestService.instance.latest();
          if (request?.premiumOn ?? false) break;
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        expect(request?.premiumOn, isTrue);
        final refresh = find.text('Refresh status');
        await tester.ensureVisible(refresh);
        await tester.tap(refresh);
        for (var i = 0; i < 200; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 100));
          await tester.pump();
          if (service.state.value.plan?.premium ?? false) break;
        }
        expect(
          find.byKey(const ValueKey('premium-request-on')),
          findsOneWidget,
        );
        expect(service.state.value.error, isNull);
        expect(service.state.value.plan?.premium, isTrue);
        expect(await db.cloudDirtyRows('products'), isEmpty);
        expect(await db.getSyncConflicts(), isEmpty);
        expect((await db.getShopProfile())!.phone, '+919123456789');
        expect((await db.getShopProfile())!.address, 'Local profile address');
        expect(
          (await db.getAllProducts()).any((p) => p.name == 'Offline Rice'),
          isTrue,
        );
        await verifyCleanRestore(run, email, password);
        await tester.pumpAndSettle();
        await binding.convertFlutterSurfaceToImage();
        await tester.pump();
        final bytes = await binding.takeScreenshot('premium-activated');
        // Ask Android to create its scoped external directory; hardcoding
        // Android/data fails on a fresh installation under scoped storage.
        final output = await getExternalStorageDirectory();
        expect(output, isNotNull);
        await File('${output!.path}/premium-activated.png').writeAsBytes(bytes);
      } finally {
        await service.clearConfig();
        await DatabaseHelper.instance.close();
        DatabaseHelper.databaseFileName = oldFile;
        for (final key in prefs.getKeys()) {
          await prefs.remove(key);
        }
        for (final entry in originalPrefs.entries) {
          final value = entry.value;
          if (value is String) await prefs.setString(entry.key, value);
          if (value is bool) await prefs.setBool(entry.key, value);
          if (value is int) await prefs.setInt(entry.key, value);
          if (value is double) await prefs.setDouble(entry.key, value);
          if (value is List<String>) {
            await prefs.setStringList(entry.key, value);
          }
        }
        if (oldRefresh == null) {
          await secure.delete(key: 'storely_api_refresh_token');
        } else {
          await secure.write(
            key: 'storely_api_refresh_token',
            value: oldRefresh,
          );
        }
      }
    },
  );
}
