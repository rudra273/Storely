import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../db/database_helper.dart';
import '../../models/bill.dart';
import '../../models/bill_settings.dart';
import '../../models/shop_profile.dart';
import 'printer_transport.dart';
import 'receipt_builder.dart';
import 'receipt_image.dart';

export 'printer_transport.dart';

/// This phone's receipt printer (per phone, never synced): Bluetooth
/// (paired in Android settings first) or USB (OTG cable). Remembers the
/// chosen printer and paper width and prints to it.
class ThermalPrinterService extends ChangeNotifier {
  static final ThermalPrinterService instance = ThermalPrinterService();

  /// [transports] replaces the real Bluetooth / USB connections in tests.
  ThermalPrinterService({
    Map<PrinterConnectionType, PrinterTransport>? transports,
  }) : _transports =
           transports ??
           const {
             PrinterConnectionType.bluetooth: BluetoothPrinterTransport(),
             PrinterConnectionType.usb: UsbPrinterTransport(),
           };

  // Key names predate USB printing: printer_mac holds the Bluetooth MAC or
  // the USB "vendorId:productId"; a missing printer_type means Bluetooth.
  static const macKey = 'printer_mac';
  static const nameKey = 'printer_name';
  static const paperKey = 'printer_paper';
  static const typeKey = 'printer_type';

  final Map<PrinterConnectionType, PrinterTransport> _transports;
  PrinterDevice? _device;
  ReceiptPaper _paper = ReceiptPaper.mm58;
  bool _busy = false;

  bool get isConfigured => _device != null;
  PrinterDevice? get device => _device;
  String? get printerName => _device?.name;
  ReceiptPaper get paper => _paper;

  /// The saved printer's connection, or Bluetooth when none is saved.
  PrinterConnectionType get connectionType =>
      _device?.type ?? PrinterConnectionType.bluetooth;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final address = prefs.getString(macKey);
    _device = address == null
        ? null
        : PrinterDevice(
            type: PrinterConnectionType.parse(prefs.getString(typeKey)),
            address: address,
            name: prefs.getString(nameKey) ?? 'Printer',
          );
    _paper = prefs.getString(paperKey) == ReceiptPaper.mm80.name
        ? ReceiptPaper.mm80
        : ReceiptPaper.mm58;
  }

  /// Printers of [type] this phone can use now (paired Bluetooth printers,
  /// or attached USB printers).
  Future<List<PrinterDevice>> devices(PrinterConnectionType type) =>
      _transports[type]!.devices();

  /// Asks for access to [device] (USB permission), then saves it as this
  /// phone's printer.
  Future<void> choose({
    required PrinterDevice device,
    required ReceiptPaper paper,
  }) async {
    await _transports[device.type]!.prepare(device);
    final previous = _device;
    if (previous != null && previous.type != device.type) {
      await _transports[previous.type]!.disconnect();
    }
    _device = device;
    _paper = paper;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(macKey, device.address);
    await prefs.setString(nameKey, device.name);
    await prefs.setString(typeKey, device.type.name);
    await prefs.setString(paperKey, paper.name);
    notifyListeners();
  }

  Future<void> setPaper(ReceiptPaper paper) async {
    _paper = paper;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(paperKey, paper.name);
    notifyListeners();
  }

  Future<void> forget() async {
    final previous = _device;
    _device = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(macKey);
    await prefs.remove(nameKey);
    await prefs.remove(typeKey);
    if (previous != null) await _transports[previous.type]!.disconnect();
    notifyListeners();
  }

  /// Prints [bill]. [settings] overrides the saved bill settings for this
  /// print only, e.g. the checkout's "Invoice options".
  Future<void> printBill(Bill bill, {BillSettings? settings}) async {
    final db = DatabaseHelper.instance;
    final shop = await db.getShopProfile();
    settings ??= await db.getBillSettings();
    final bytes = await receiptBytes(
      bill: bill,
      shop: shop,
      settings: settings,
      paper: _paper,
      profile: await CapabilityProfile.load(),
    );
    await _send(bytes);
  }

  /// ESC/POS bytes for [bill]: one receipt (ending in a cut) per copy in
  /// [BillSettings.printCopies], each labelled when copies are labelled.
  /// Text mode, or a raster image when the text is not Latin (Hindi, ₹).
  static Future<List<int>> receiptBytes({
    required Bill bill,
    required ShopProfile? shop,
    required BillSettings settings,
    required ReceiptPaper paper,
    required CapabilityProfile profile,
  }) async => ReceiptBuilder.needsImageMode(bill, shop, settings)
      ? await ReceiptImage.build(
          bill: bill,
          shop: shop,
          settings: settings,
          paper: paper,
          profile: profile,
        )
      : ReceiptBuilder.build(
          bill: bill,
          shop: shop,
          settings: settings,
          paper: paper,
          profile: profile,
        );

  Future<void> testPrint() async {
    final shop = await DatabaseHelper.instance.getShopProfile();
    final profile = await CapabilityProfile.load();
    final gen = Generator(_paper.size, profile);
    await _send([
      ...gen.reset(),
      ...gen.text(
        'Storely test print',
        styles: const PosStyles(align: PosAlign.center, bold: true),
      ),
      ...gen.text(
        shop?.name ?? '',
        styles: const PosStyles(align: PosAlign.center),
      ),
      ...gen.text(
        '${_paper == ReceiptPaper.mm58 ? '58' : '80'} mm paper',
        styles: const PosStyles(align: PosAlign.center),
      ),
      ...gen.hr(),
      ...gen.text('If you can read this, printing works.'),
      ...gen.feed(3),
      ...gen.cut(),
    ]);
  }

  Future<void> _send(List<int> bytes) async {
    final device = _device;
    if (device == null) {
      throw const PrinterException('Choose a receipt printer first.');
    }
    if (_busy) throw const PrinterException('Already printing.');
    _busy = true;
    try {
      await _transports[device.type]!.send(device, bytes);
    } finally {
      _busy = false;
    }
  }
}

/// Short label for settings rows.
String printerLabel(
  ThermalPrinterService printer, {
  String notConfigured = 'Not set',
  String fallbackName = 'Printer',
}) => printer.isConfigured
    ? '${printer.printerName ?? fallbackName} · '
          '${printer.connectionType == PrinterConnectionType.usb ? 'USB · ' : ''}'
          '${printer.paper == ReceiptPaper.mm58 ? '58' : '80'} mm'
    : notConfigured;
