import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../l10n/l10n.dart';
import '../../services/thermal/receipt_builder.dart';
import '../../services/thermal/thermal_printer_service.dart';
import '../../theme/app_theme.dart';
import 'bill_settings/settings_rows.dart';
import 'bill_settings/template_choice.dart';

/// One place for this phone's receipt printer: connection (Bluetooth or
/// USB) and device, paper width, receipt style and a test print.
///
/// The printer and paper are per phone (SharedPreferences, never synced);
/// the receipt style is the shop's Bill Settings thermal_template, so it
/// syncs like the rest of the bill settings.
class PrinterSetupScreen extends StatefulWidget {
  /// The printer to set up; [ThermalPrinterService.instance] by default.
  final ThermalPrinterService? printer;

  const PrinterSetupScreen({super.key, this.printer});

  @override
  State<PrinterSetupScreen> createState() => _PrinterSetupScreenState();
}

enum _Section { connection, style, test }

class _PrinterSetupScreenState extends State<PrinterSetupScreen> {
  late final ThermalPrinterService _printer =
      widget.printer ?? ThermalPrinterService.instance;
  late PrinterConnectionType _type = _printer.connectionType;
  late ReceiptPaper _paper = _printer.paper;
  List<PrinterDevice>? _found;
  String? _style;
  bool _busy = false;
  String? _message;

  /// Which section [_message] belongs to, so it shows next to what the
  /// person just tapped instead of off screen.
  _Section _messageAt = _Section.connection;

  @override
  void initState() {
    super.initState();
    _loadStyle();
  }

  Future<void> _loadStyle() async {
    try {
      final settings = await DatabaseHelper.instance.getBillSettings();
      if (!mounted) return;
      setState(
        () => _style = TemplateChoice.all(thermal: true)
            .firstWhere(
              (c) => c.id == settings.thermalTemplate,
              orElse: () => TemplateChoice.all(thermal: true).first,
            )
            .id,
      );
    } catch (_) {
      // The style row stays hidden; printing still works.
    }
  }

  void _setType(PrinterConnectionType type) {
    if (type == _type) return;
    setState(() {
      _type = type;
      _found = null;
      _message = null;
    });
  }

  Future<void> _find() async {
    final l10n = context.l10n;
    await _run(_Section.connection, () async {
      final found = await _printer.devices(_type);
      if (!mounted) return;
      setState(() {
        _found = found;
        if (found.isEmpty) {
          _message = _type == PrinterConnectionType.usb
              ? l10n.prNoUsb
              : l10n.prNoBluetooth;
        }
      });
    });
  }

  Future<void> _choose(PrinterDevice device) async {
    await _run(_Section.connection, () async {
      await _printer.choose(device: device, paper: _paper);
      if (!mounted) return;
      setState(() => _found = null);
    });
  }

  Future<void> _setPaper(ReceiptPaper paper) async {
    setState(() => _paper = paper);
    await _printer.setPaper(paper);
  }

  Future<void> _setStyle(String id) async {
    final l10n = context.l10n;
    final previous = _style;
    setState(() => _style = id);
    try {
      final db = DatabaseHelper.instance;
      final settings = await db.getBillSettings();
      await db.saveBillSettings(settings.copyWith(thermalTemplate: id));
      if (!mounted) return;
      setState(() {
        _messageAt = _Section.style;
        _message = l10n.prStyleSaved;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _style = previous;
        _messageAt = _Section.style;
        _message = '${l10n.prStyleFailed} ${friendlyError(error)}';
      });
    }
  }

  Future<void> _test() async {
    final l10n = context.l10n;
    await _run(_Section.test, () async {
      await _printer.testPrint();
      if (!mounted) return;
      setState(() => _message = l10n.prTestSent);
    });
  }

  Future<void> _forget() async {
    await _run(_Section.test, () async {
      await _printer.forget();
      if (!mounted) return;
      setState(() {});
    });
  }

  /// The progress bar and message for [section], when they belong there.
  List<Widget> _status(_Section section) => [
    if (_busy && _messageAt == section)
      const BillSettingsField(child: LinearProgressIndicator(minHeight: 2)),
    if (_message != null && _messageAt == section)
      BillSettingsField(
        child: Text(
          _message!,
          key: const ValueKey('printer-message'),
          style: AppText.caption,
        ),
      ),
  ];

  Future<void> _run(_Section at, Future<void> Function() action) async {
    if (_busy) return;
    final unreachable = context.l10n.prUnreachable;
    setState(() {
      _busy = true;
      _messageAt = at;
      _message = null;
    });
    try {
      await action();
    } on PrinterException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (_) {
      if (mounted) setState(() => _message = unreachable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final device = _printer.device;
    final found = _found;
    final style = _style;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.prTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
          children: [
            BillSettingsHeader(
              l10n.prConnection,
              subtitle: l10n.prConnectionHint,
            ),
            BillSettingsField(
              child: SegmentedButton<PrinterConnectionType>(
                segments: [
                  ButtonSegment(
                    value: PrinterConnectionType.bluetooth,
                    icon: const Icon(Icons.bluetooth_rounded),
                    label: Text(
                      l10n.prBluetooth,
                      key: const ValueKey('printer-type-bluetooth'),
                    ),
                  ),
                  ButtonSegment(
                    value: PrinterConnectionType.usb,
                    icon: const Icon(Icons.usb_rounded),
                    label: Text(
                      l10n.prUsb,
                      key: const ValueKey('printer-type-usb'),
                    ),
                  ),
                ],
                selected: {_type},
                showSelectedIcon: false,
                onSelectionChanged: _busy
                    ? null
                    : (value) => _setType(value.first),
              ),
            ),
            _CurrentPrinter(device: device),
            BillSettingsField(
              child: Text(
                _type == PrinterConnectionType.usb
                    ? l10n.prUsbHint
                    : l10n.prBluetoothHint,
                style: AppText.caption.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              ),
            ),
            if (found != null)
              for (final candidate in found)
                ListTile(
                  key: ValueKey('printer-device-${candidate.address}'),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  leading: Icon(
                    candidate.type == PrinterConnectionType.usb
                        ? Icons.usb_rounded
                        : Icons.print_outlined,
                  ),
                  title: Text(candidate.name, style: AppText.body),
                  subtitle: Text(candidate.address, style: AppText.caption),
                  trailing: candidate == device
                      ? Icon(
                          Icons.check_rounded,
                          color: AppColors.tintOf(context),
                        )
                      : null,
                  onTap: _busy ? null : () => _choose(candidate),
                ),
            BillSettingsField(
              child: OutlinedButton.icon(
                key: const ValueKey('printer-find'),
                onPressed: _busy ? null : _find,
                icon: Icon(
                  _type == PrinterConnectionType.usb
                      ? Icons.usb_rounded
                      : Icons.bluetooth_searching_rounded,
                ),
                label: Text(l10n.prFind),
              ),
            ),
            ..._status(_Section.connection),
            BillSettingsHeader(l10n.prPaper),
            BillSettingsChoices<ReceiptPaper>(
              label: l10n.prPaper,
              keyPrefix: 'printer-paper',
              options: [
                (ReceiptPaper.mm58, l10n.prPaper58),
                (ReceiptPaper.mm80, l10n.prPaper80),
              ],
              selected: _paper,
              onSelected: _setPaper,
            ),
            if (style != null) ...[
              BillSettingsHeader(l10n.prStyle, subtitle: l10n.prStyleHint),
              BillSettingsChoices<String>(
                label: l10n.prStyle,
                keyPrefix: 'printer-style',
                options: [
                  for (final choice in TemplateChoice.all(thermal: true))
                    (choice.id, choice.name),
                ],
                selected: style,
                onSelected: _setStyle,
              ),
              ..._status(_Section.style),
            ],
            BillSettingsHeader(l10n.prTest),
            ..._status(_Section.test),
            BillSettingsField(
              child: FilledButton.icon(
                key: const ValueKey('printer-test'),
                onPressed: _busy || device == null ? null : _test,
                icon: const Icon(Icons.receipt_long_rounded),
                label: Text(l10n.prTest),
              ),
            ),
            if (device != null)
              BillSettingsField(
                child: TextButton(
                  key: const ValueKey('printer-forget'),
                  onPressed: _busy ? null : _forget,
                  child: Text(l10n.prForget),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The saved printer, or "No printer chosen".
class _CurrentPrinter extends StatelessWidget {
  final PrinterDevice? device;

  const _CurrentPrinter({required this.device});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final device = this.device;
    return ListTile(
      key: const ValueKey('printer-current'),
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      leading: Icon(
        device == null
            ? Icons.print_disabled_outlined
            : device.type == PrinterConnectionType.usb
            ? Icons.usb_rounded
            : Icons.bluetooth_rounded,
        color: device == null
            ? AppColors.secondaryLabelOf(context)
            : AppColors.tintOf(context),
      ),
      title: Text(
        device == null ? l10n.prNotChosen : l10n.prPrintingTo(device.name),
        style: AppText.body,
      ),
      subtitle: device == null
          ? null
          : Text(
              device.type == PrinterConnectionType.usb
                  ? l10n.prUsb
                  : l10n.prBluetooth,
              style: AppText.caption.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
    );
  }
}
