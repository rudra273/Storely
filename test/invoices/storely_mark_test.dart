import 'dart:convert';
import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/invoice/invoice_renderer.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/templates/template_registry.dart';
import 'package:storely/services/thermal/receipt_builder.dart';

import '../support/invoice_template_samples.dart';
import '../support/pdf_fingerprint.dart';
import '../support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the mark is drawn on every design and never adds a page', () async {
    final cases = templateCases();
    for (final name in ['gst_intra', 'non_gst', 'items_40']) {
      final c = cases[name]!;
      for (final paper in [InvoicePaper.a4, InvoicePaper.a5]) {
        for (final template in InvoiceTemplates.pages) {
          Future<Uint8List> render(bool mark) => InvoiceRenderer.renderPage(
            InvoiceView.build(
              bill: c.bill,
              shop: c.shop,
              settings: c.settings.copyWith(showStorelyMark: mark),
              paper: paper,
            ),
            template,
          );
          final label = '${template.id} ${paper.setting} $name';
          final marked = await render(true);
          final plain = await render(false);
          expect(
            pdfFingerprint(marked),
            isNot(pdfFingerprint(plain)),
            reason: label,
          );
          expect(_pages(plain), greaterThan(0), reason: label);
          expect(_pages(marked), _pages(plain), reason: label);
        }
      }
    }
  });

  test('receipts print the words last in text mode, unless hidden', () async {
    final c = templateCases()['gst_intra']!;
    final profile = await CapabilityProfile.load();
    for (final template in InvoiceTemplates.thermals) {
      for (final mark in [true, false]) {
        final text = latin1.decode(
          ReceiptBuilder.build(
            bill: c.bill,
            shop: c.shop,
            settings: c.settings.copyWith(
              thermalTemplate: template.id,
              showStorelyMark: mark,
            ),
            paper: ReceiptPaper.mm58,
            profile: profile,
          ),
        );
        expect(text.contains('by Storely'), mark, reason: template.id);
      }
    }
  });

  group('hiding the mark', () {
    final db = DatabaseHelper.instance;
    setUpAll(initTestDatabase);
    setUp(() => resetTestDatabase());
    tearDown(() => db.isPremiumShop = null);
    tearDownAll(db.close);

    test('is saved, and counts only while the shop is on Premium', () async {
      expect((await db.getBillSettings()).showStorelyMark, isTrue);

      db.isPremiumShop = () => true;
      await db.saveBillSettings(
        (await db.getBillSettings()).copyWith(showStorelyMark: false),
      );
      expect((await db.getBillSettings()).showStorelyMark, isFalse);

      // Not known yet (offline start): the saved choice counts.
      db.isPremiumShop = () => null;
      expect((await db.getBillSettings()).showStorelyMark, isFalse);

      // Premium ended: the mark is back, and saving something else keeps the
      // choice for when Premium returns.
      db.isPremiumShop = () => false;
      final lapsed = await db.getBillSettings();
      expect(lapsed.showStorelyMark, isTrue);
      await db.saveBillSettings(lapsed.copyWith(footerText: 'Come again'));
      db.isPremiumShop = () => true;
      expect((await db.getBillSettings()).showStorelyMark, isFalse);
      expect((await db.getBillSettings()).footerText, 'Come again');
    });
  });
}

int _pages(List<int> pdf) =>
    RegExp(r'/Type\s*/Page(?![a-z])').allMatches(latin1.decode(pdf)).length;
