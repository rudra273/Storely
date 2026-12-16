import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:storely/l10n/l10n.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/screens/store/printer_setup_screen.dart';
import 'package:storely/services/thermal/receipt_builder.dart';
import 'package:storely/services/thermal/thermal_printer_service.dart';
import 'package:storely/theme/app_theme.dart';

import '../support/bill_settings_harness.dart';

class _FakeTransport implements PrinterTransport {
  @override
  final PrinterConnectionType type;
  final List<PrinterDevice> found;
  final sent = <List<int>>[];

  _FakeTransport(this.type, this.found);

  @override
  Future<List<PrinterDevice>> devices() async => found;

  @override
  Future<void> prepare(PrinterDevice device) async {}

  @override
  Future<void> send(PrinterDevice device, List<int> bytes) async =>
      sent.add(bytes);

  @override
  Future<void> disconnect() async {}
}

void main() {
  final h = BillSettingsHarness('printer-setup-screen-test.db')..register();
  Finder key(String value) => find.byKey(ValueKey(value));

  const usbPrinter = PrinterDevice(
    type: PrinterConnectionType.usb,
    address: '1155:22339',
    name: 'POS-80',
  );

  testWidgets('choose a USB printer, paper, style and test print', (
    tester,
  ) async {
    await tester.runAsync(h.db.getBillSettings);
    final usb = _FakeTransport(PrinterConnectionType.usb, [usbPrinter]);
    final printer = ThermalPrinterService(
      transports: {
        PrinterConnectionType.bluetooth: _FakeTransport(
          PrinterConnectionType.bluetooth,
          const [],
        ),
        PrinterConnectionType.usb: usb,
      },
    );
    tester.view.physicalSize = const Size(1000, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: StorelyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: PrinterSetupScreen(printer: printer),
      ),
    );
    await h.settle(tester);

    expect(find.text('Receipt printer'), findsOneWidget);
    expect(find.text('No printer chosen'), findsOneWidget);
    expect(
      tester.widget<FilledButton>(key('printer-test')).onPressed,
      isNull,
      reason: 'nothing to test until a printer is chosen',
    );

    // Bluetooth with no paired printers explains what to do.
    await tester.tap(key('printer-find'));
    await h.settle(tester, rounds: 3);
    expect(find.textContaining('No paired printers'), findsOneWidget);
    // It shows by the Find button, not down by Test print (off screen).
    expect(
      tester.getTopLeft(key('printer-message')).dy,
      lessThan(tester.getTopLeft(key('printer-paper-${ReceiptPaper.mm58}')).dy),
    );

    // Switch to USB, find and choose the printer.
    await tester.tap(key('printer-type-usb'));
    await tester.pump();
    expect(find.textContaining('USB OTG cable'), findsOneWidget);
    await tester.tap(key('printer-find'));
    await h.settle(tester, rounds: 3);
    await tester.tap(key('printer-device-1155:22339'));
    await h.settle(tester, rounds: 3);
    expect(find.text('Printing to POS-80'), findsOneWidget);
    expect(printer.device, usbPrinter);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('printer_type'), 'usb');

    // Paper.
    await tester.tap(key('printer-paper-${ReceiptPaper.mm80}'));
    await h.settle(tester, rounds: 2);
    expect(printer.paper, ReceiptPaper.mm80);

    // Receipt style saves to Bill Settings (synced).
    const style = 'advanced';
    expect(style, isNot(BillSettings.defaultThermalTemplate));
    await tester.tap(key('printer-style-$style'));
    await h.settle(tester, rounds: 4);
    final saved = (await tester.runAsync(h.db.getBillSettings))!;
    expect(saved.thermalTemplate, style);
    expect(find.text('Receipt style saved.'), findsOneWidget);

    // Test print goes to the USB printer.
    await tester.ensureVisible(key('printer-test'));
    await tester.tap(key('printer-test'));
    await h.settle(tester, rounds: 4);
    expect(usb.sent, hasLength(1));
    expect(find.text('Test receipt sent.'), findsOneWidget);

    // Forget.
    await tester.ensureVisible(key('printer-forget'));
    await tester.tap(key('printer-forget'));
    await h.settle(tester, rounds: 3);
    expect(printer.isConfigured, isFalse);
    expect(find.text('No printer chosen'), findsOneWidget);
  });
}
