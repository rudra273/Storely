import 'dart:convert';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:storely/db/database_helper.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/templates/invoice_template.dart';
import 'package:storely/invoice/templates/template_registry.dart';
import 'package:storely/services/bill_share.dart';
import 'package:storely/services/thermal/receipt_builder.dart';
import 'package:storely/services/thermal/thermal_printer_service.dart';

import '../support/invoice_template_samples.dart';
import '../support/pdf_text.dart';
import '../support/test_database.dart';

/// Records what the printer service sends instead of touching hardware.
class FakeTransport implements PrinterTransport {
  @override
  final PrinterConnectionType type;
  final List<PrinterDevice> found;
  final sent = <List<int>>[];
  final prepared = <PrinterDevice>[];
  int disconnects = 0;
  PrinterException? failPrepare;

  FakeTransport(this.type, {this.found = const []});

  @override
  Future<List<PrinterDevice>> devices() async => found;

  @override
  Future<void> prepare(PrinterDevice device) async {
    if (failPrepare != null) throw failPrepare!;
    prepared.add(device);
  }

  @override
  Future<void> send(PrinterDevice device, List<int> bytes) async =>
      sent.add(bytes);

  @override
  Future<void> disconnect() async => disconnects++;
}

int _cuts(List<int> b) {
  var n = 0;
  for (var i = 0; i + 1 < b.length; i++) {
    if (b[i] == 0x1D && b[i + 1] == 0x56) n++;
  }
  return n;
}

const _usbPrinter = PrinterDevice(
  type: PrinterConnectionType.usb,
  address: '1155:22339',
  name: 'POS-80',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final cases = templateCases();
  late CapabilityProfile profile;
  setUpAll(() async {
    profile = await CapabilityProfile.load();
    await initTestDatabase();
  });

  group('copies on thermal', () {
    final c = cases['gst_intra']!;

    Future<List<int>> bytes(int copies, {bool labels = true, String? style}) =>
        ThermalPrinterService.receiptBytes(
          bill: c.bill,
          shop: c.shop,
          settings: c.settings.copyWith(
            printCopies: copies,
            copyLabels: labels,
            thermalTemplate: style,
          ),
          paper: ReceiptPaper.mm80,
          profile: profile,
        );

    test('one copy is byte-identical to the plain receipt', () async {
      for (final style in ['compact', 'advanced', 'simple', 'classic']) {
        final settings = c.settings.copyWith(thermalTemplate: style);
        final plain = InvoiceTemplates.thermal(style).buildEscPos(
          InvoiceView.build(
            bill: c.bill,
            shop: c.shop,
            settings: settings,
            paper: InvoicePaper.fromReceipt(ReceiptPaper.mm80),
          ),
          ThermalSpec.of(ReceiptPaper.mm80),
          profile,
        );
        final one = await bytes(1, style: style);
        expect(one, plain, reason: style);
        expect(latin1.decode(one), isNot(contains('ORIGINAL FOR')));
      }
    });

    test('three labelled copies: three receipts, labels in order', () async {
      final out = await bytes(3);
      final text = latin1.decode(out);
      expect(_cuts(out), 3);
      final original = text.indexOf('ORIGINAL FOR RECIPIENT');
      final duplicate = text.indexOf('DUPLICATE FOR TRANSPORTER');
      final triplicate = text.indexOf('TRIPLICATE FOR SUPPLIER');
      expect(original, isNonNegative);
      expect(duplicate, greaterThan(original));
      expect(triplicate, greaterThan(duplicate));
    });

    test('unlabelled copies print the same receipt N times', () async {
      final one = await bytes(1, labels: false);
      final two = await bytes(2, labels: false);
      expect(_cuts(two), 2);
      expect(latin1.decode(two), isNot(contains('ORIGINAL FOR')));
      expect(two.length, one.length * 2);
    });

    test('image mode draws the label on each copy page', () async {
      // Image mode rasterises one receipt page per copy; check the label is
      // drawn on the page each style builds for a labelled copy.
      final hindi = cases['hindi']!;
      final settings = hindi.settings.copyWith(
        printCopies: 2,
        copyLabels: true,
      );
      expect(
        ReceiptBuilder.needsImageMode(hindi.bill, hindi.shop, settings),
        isTrue,
      );
      final view = InvoiceView.build(
        bill: c.bill,
        shop: c.shop,
        settings: c.settings.copyWith(printCopies: 2, copyLabels: true),
        paper: InvoicePaper.fromReceipt(ReceiptPaper.mm58),
      );
      expect(view.copies, [
        'ORIGINAL FOR RECIPIENT',
        'DUPLICATE FOR TRANSPORTER',
      ]);
      for (final template in InvoiceTemplates.thermals) {
        for (final label in view.copies) {
          final doc = pw.Document()
            ..addPage(
              template.buildPage(
                view.forCopy(label),
                ThermalSpec.of(ReceiptPaper.mm58),
              ),
            );
          expect(
            pdfText(await doc.save()).replaceAll(' ', ''),
            contains(label!.replaceAll(' ', '')),
            reason: template.id,
          );
        }
      }
    });
  });

  group('connection type', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('missing or unknown type means Bluetooth', () {
      expect(
        PrinterConnectionType.parse(null),
        PrinterConnectionType.bluetooth,
      );
      expect(
        PrinterConnectionType.parse('serial'),
        PrinterConnectionType.bluetooth,
      );
      expect(PrinterConnectionType.parse('usb'), PrinterConnectionType.usb);
    });

    test(
      'a printer saved before USB support still loads as Bluetooth',
      () async {
        SharedPreferences.setMockInitialValues({
          'printer_mac': '66:22:AA:BB:CC:DD',
          'printer_name': 'RPP02N',
          'printer_paper': 'mm80',
        });
        final bt = FakeTransport(PrinterConnectionType.bluetooth);
        final service = ThermalPrinterService(
          transports: {
            PrinterConnectionType.bluetooth: bt,
            PrinterConnectionType.usb: FakeTransport(PrinterConnectionType.usb),
          },
        );
        await service.load();
        expect(service.isConfigured, isTrue);
        expect(service.connectionType, PrinterConnectionType.bluetooth);
        expect(service.device!.address, '66:22:AA:BB:CC:DD');
        expect(service.printerName, 'RPP02N');
        expect(service.paper, ReceiptPaper.mm80);
        expect(printerLabel(service), 'RPP02N · 80 mm');
      },
    );

    test(
      'choosing a USB printer persists its type and survives a restart',
      () async {
        final bt = FakeTransport(PrinterConnectionType.bluetooth);
        final usb = FakeTransport(PrinterConnectionType.usb);
        final transports = {
          PrinterConnectionType.bluetooth: bt,
          PrinterConnectionType.usb: usb,
        };
        final service = ThermalPrinterService(transports: transports);
        await service.choose(
          device: const PrinterDevice(
            type: PrinterConnectionType.bluetooth,
            address: 'AA',
            name: 'BT',
          ),
          paper: ReceiptPaper.mm58,
        );
        await service.choose(device: _usbPrinter, paper: ReceiptPaper.mm80);
        expect(usb.prepared, [_usbPrinter]);
        expect(bt.disconnects, 1, reason: 'switching away drops Bluetooth');

        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('printer_type'), 'usb');
        expect(prefs.getString('printer_mac'), '1155:22339');

        final restarted = ThermalPrinterService(transports: transports);
        await restarted.load();
        expect(restarted.device, _usbPrinter);
        expect(restarted.connectionType, PrinterConnectionType.usb);
        expect(restarted.paper, ReceiptPaper.mm80);
        expect(printerLabel(restarted), 'POS-80 · USB · 80 mm');

        await restarted.forget();
        expect(restarted.isConfigured, isFalse);
        expect(prefs.getString('printer_type'), isNull);
        expect(usb.disconnects, 1);
      },
    );

    test('a refused USB permission does not save the printer', () async {
      final usb = FakeTransport(PrinterConnectionType.usb)
        ..failPrepare = const PrinterException('denied');
      final service = ThermalPrinterService(
        transports: {
          PrinterConnectionType.bluetooth: FakeTransport(
            PrinterConnectionType.bluetooth,
          ),
          PrinterConnectionType.usb: usb,
        },
      );
      await expectLater(
        service.choose(device: _usbPrinter, paper: ReceiptPaper.mm58),
        throwsA(isA<PrinterException>()),
      );
      expect(service.isConfigured, isFalse);
    });

    test('printBill sends every copy to the saved USB printer', () async {
      await DatabaseHelper.instance.close();
      DatabaseHelper.databaseFileName = 'thermal-printing-test.db';
      await deleteDatabase(await DatabaseHelper.databasePath());
      addTearDown(() async {
        await DatabaseHelper.instance.close();
        await deleteDatabase(await DatabaseHelper.databasePath());
        DatabaseHelper.databaseFileName = 'storely.db';
      });
      final bt = FakeTransport(PrinterConnectionType.bluetooth);
      final usb = FakeTransport(PrinterConnectionType.usb);
      final service = ThermalPrinterService(
        transports: {
          PrinterConnectionType.bluetooth: bt,
          PrinterConnectionType.usb: usb,
        },
      );
      final c = cases['non_gst']!;
      await expectLater(
        service.printBill(c.bill, settings: c.settings),
        throwsA(isA<PrinterException>()),
        reason: 'no printer chosen yet',
      );
      await service.choose(device: _usbPrinter, paper: ReceiptPaper.mm58);
      await service.printBill(
        c.bill,
        settings: c.settings.copyWith(printCopies: 2, copyLabels: true),
      );
      expect(bt.sent, isEmpty);
      expect(usb.sent, hasLength(1));
      expect(_cuts(usb.sent.single), 2);
      expect(latin1.decode(usb.sent.single), contains('DUPLICATE FOR'));
    });
  });

  group('USB transport', () {
    const channel = MethodChannel(UsbPrinterTransport.channelName);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<MethodCall> calls;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    void fake(Future<Object?> Function(MethodCall call) handler) {
      calls = [];
      messenger.setMockMethodCallHandler(channel, (call) {
        calls.add(call);
        return handler(call);
      });
    }

    const transport = UsbPrinterTransport();

    test('lists attached printers', () async {
      fake(
        (call) async => [
          {'id': '1155:22339', 'name': 'POS-80'},
          {'id': '1:2', 'name': ''},
        ],
      );
      final devices = await transport.devices();
      expect(calls.single.method, 'list');
      expect(devices.first, _usbPrinter);
      expect(devices.first.name, 'POS-80');
      expect(devices.last.name, 'USB printer');
      expect(devices.last.type, PrinterConnectionType.usb);
    });

    test('sends the ESC/POS bytes to the device', () async {
      fake((call) async => null);
      await transport.send(_usbPrinter, [0x1B, 0x40, 0x41]);
      expect(calls.single.method, 'write');
      final args = calls.single.arguments as Map;
      expect(args['id'], '1155:22339');
      expect(args['bytes'], Uint8List.fromList([0x1B, 0x40, 0x41]));
    });

    test('permission: granted passes, refused throws', () async {
      fake((call) async => true);
      await transport.prepare(_usbPrinter);
      expect(calls.single.method, 'requestPermission');
      expect((calls.single.arguments as Map)['id'], '1155:22339');

      fake((call) async => false);
      await expectLater(
        transport.prepare(_usbPrinter),
        throwsA(
          isA<PrinterException>().having(
            (e) => e.message,
            'message',
            contains('not allowed'),
          ),
        ),
      );
    });

    test('platform errors become clear printer messages', () async {
      final expected = {
        'NOT_FOUND': 'not connected',
        'PERMISSION_DENIED': 'not allowed',
        'NO_USB_HOST': 'does not support USB',
        'NO_ENDPOINT': 'not a receipt printer',
        'WRITE_FAILED': 'Could not print',
      };
      for (final entry in expected.entries) {
        fake((call) async => throw PlatformException(code: entry.key));
        await expectLater(
          transport.send(_usbPrinter, const [0]),
          throwsA(
            isA<PrinterException>().having(
              (e) => e.message,
              'message',
              contains(entry.value),
            ),
          ),
          reason: entry.key,
        );
      }
    });

    test('no channel (not Android) is a printer error', () async {
      messenger.setMockMethodCallHandler(channel, null);
      await expectLater(transport.devices(), throwsA(isA<PrinterException>()));
    });
  });

  test('print dialog job name is the bill number', () {
    final bill = cases['gst_intra']!.bill;
    expect(BillShare.printJobName(bill), bill.billNumber);
    expect(
      BillShare.printJobName(bill.copyWith(billNumber: ' ')),
      isNot(isEmpty),
    );
  });
}
