import 'package:flutter/services.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

/// A printer problem worth showing to the shopkeeper as is.
class PrinterException implements Exception {
  final String message;

  const PrinterException(this.message);

  @override
  String toString() => message;
}

/// How the phone reaches the receipt printer. Stored by [name] in
/// SharedPreferences, so the names must never change.
enum PrinterConnectionType {
  bluetooth,
  usb;

  /// A saved value; missing or unknown means Bluetooth (the only kind
  /// before USB printing existed).
  static PrinterConnectionType parse(String? value) =>
      value == usb.name ? usb : bluetooth;
}

/// A printer the phone can print to.
class PrinterDevice {
  final PrinterConnectionType type;

  /// Bluetooth MAC address, or USB "vendorId:productId" (stable across
  /// re-plugging, unlike the USB device path).
  final String address;
  final String name;

  const PrinterDevice({
    required this.type,
    required this.address,
    required this.name,
  });

  @override
  bool operator ==(Object other) =>
      other is PrinterDevice && other.type == type && other.address == address;

  @override
  int get hashCode => Object.hash(type, address);
}

/// One way of sending ESC/POS bytes to a printer (Bluetooth, USB).
abstract class PrinterTransport {
  PrinterConnectionType get type;

  /// Printers this phone can use right now.
  Future<List<PrinterDevice>> devices();

  /// Asks for whatever access [device] needs before printing (USB
  /// permission). Throws [PrinterException] when refused.
  Future<void> prepare(PrinterDevice device);

  /// Sends [bytes] to [device]. Throws [PrinterException] on failure.
  Future<void> send(PrinterDevice device, List<int> bytes);

  /// Drops any open connection.
  Future<void> disconnect();
}

/// Bluetooth printers already paired in Android Bluetooth settings
/// (print_bluetooth_thermal).
class BluetoothPrinterTransport implements PrinterTransport {
  const BluetoothPrinterTransport();

  @override
  PrinterConnectionType get type => PrinterConnectionType.bluetooth;

  @override
  Future<List<PrinterDevice>> devices() async {
    await _ready();
    final paired = await PrintBluetoothThermal.pairedBluetooths;
    return [
      for (final device in paired)
        PrinterDevice(
          type: PrinterConnectionType.bluetooth,
          address: device.macAdress,
          name: device.name,
        ),
    ];
  }

  @override
  Future<void> prepare(PrinterDevice device) => _ready();

  Future<void> _ready() async {
    if (!await PrintBluetoothThermal.isPermissionBluetoothGranted) {
      throw const PrinterException(
        'Allow "Nearby devices" for Storely to use a Bluetooth printer.',
      );
    }
    if (!await PrintBluetoothThermal.bluetoothEnabled) {
      throw const PrinterException('Turn on Bluetooth to find your printer.');
    }
  }

  @override
  Future<void> send(PrinterDevice device, List<int> bytes) async {
    if (!await PrintBluetoothThermal.connectionStatus) {
      final connected = await PrintBluetoothThermal.connect(
        macPrinterAddress: device.address,
      );
      if (!connected) {
        throw PrinterException(
          'Could not connect to ${device.name}. Check that it is on, '
          'charged and near the phone.',
        );
      }
    }
    if (!await PrintBluetoothThermal.writeBytes(bytes)) {
      throw const PrinterException('Printing failed. Try again.');
    }
  }

  @override
  Future<void> disconnect() async {
    if (await PrintBluetoothThermal.connectionStatus) {
      await PrintBluetoothThermal.disconnect;
    }
  }
}

/// USB (OTG) printers through the app's own Android channel
/// (android/app/src/main/kotlin/com/storely/UsbPrinterChannel.kt): lists
/// attached devices with a bulk OUT endpoint, asks Android for USB
/// permission and writes the ESC/POS bytes to that endpoint.
class UsbPrinterTransport implements PrinterTransport {
  static const channelName = 'storely/usb_printer';

  final MethodChannel _channel;

  const UsbPrinterTransport({
    MethodChannel channel = const MethodChannel(channelName),
  }) : _channel = channel;

  @override
  PrinterConnectionType get type => PrinterConnectionType.usb;

  @override
  Future<List<PrinterDevice>> devices() async {
    final list = await _call(
      () => _channel.invokeListMethod<Map<Object?, Object?>>('list'),
    );
    return [
      for (final device in list ?? const <Map<Object?, Object?>>[])
        PrinterDevice(
          type: PrinterConnectionType.usb,
          address: '${device['id']}',
          name: (device['name'] as String?)?.trim().isNotEmpty == true
              ? (device['name'] as String).trim()
              : 'USB printer',
        ),
    ];
  }

  @override
  Future<void> prepare(PrinterDevice device) async {
    final granted = await _call(
      () => _channel.invokeMethod<bool>('requestPermission', {
        'id': device.address,
      }),
    );
    if (granted != true) throw _permissionDenied;
  }

  @override
  Future<void> send(PrinterDevice device, List<int> bytes) => _call(
    () => _channel.invokeMethod<void>('write', {
      'id': device.address,
      'bytes': Uint8List.fromList(bytes),
    }),
  );

  /// Each write opens and closes the device, so nothing stays open.
  @override
  Future<void> disconnect() async {}

  static const _permissionDenied = PrinterException(
    'Storely was not allowed to use the USB printer. Unplug it, plug it in '
    'again and tap Allow.',
  );

  static Future<T> _call<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on MissingPluginException {
      throw const PrinterException(
        'USB printing is not available on this device.',
      );
    } on PlatformException catch (error) {
      throw switch (error.code) {
        'NO_USB_HOST' => const PrinterException(
          'This phone does not support USB printers (USB OTG).',
        ),
        'NOT_FOUND' => const PrinterException(
          'USB printer not connected. Check the OTG cable and that the '
          'printer is on.',
        ),
        'PERMISSION_DENIED' => _permissionDenied,
        'NO_ENDPOINT' => const PrinterException(
          'This USB device is not a receipt printer.',
        ),
        _ => const PrinterException(
          'Could not print to the USB printer. Unplug it, plug it in again '
          'and try again.',
        ),
      };
    }
  }
}
