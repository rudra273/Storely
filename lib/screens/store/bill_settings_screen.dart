import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../l10n/l10n.dart';
import '../../models/bill_settings.dart';
import '../../models/shop_profile.dart';
import '../../theme/app_theme.dart';
import 'bill_settings/bill_settings_form.dart';
import 'bill_settings/bill_settings_body.dart';
import 'bill_settings/preview_panel.dart';
import 'bill_settings/simple_numbering.dart';

/// Full-page editor for how invoices look: paper and template, theme
/// colour, numbering, what prints, and a live preview of the real PDF.
///
/// Self-contained: loads its own [BillSettings] + [InvoiceSeriesSettings] from
/// the database, saves on Save, and pops `true` when changes were persisted so
/// callers (Store screen, Bills screen) can refresh. Leaving with unsaved
/// changes asks first.
class BillSettingsScreen extends StatefulWidget {
  const BillSettingsScreen({super.key});

  @override
  State<BillSettingsScreen> createState() => _BillSettingsScreenState();
}

class _BillSettingsScreenState extends State<BillSettingsScreen> {
  /// Typing updates the preview after this pause.
  static const _typingDebounce = Duration(milliseconds: 300);

  final _form = BillSettingsForm();
  Timer? _textDebounce;
  BillSettings _settings = BillSettings();
  BillSettings _savedSettings = BillSettings();
  InvoiceSeriesSettings _series = const InvoiceSeriesSettings();
  InvoiceSeriesSettings _savedSeries = const InvoiceSeriesSettings();
  ShopProfile? _shop;
  SettingsEditBaseline? _baseline;
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _textDebounce?.cancel();
    for (final controller in _form.textFields) {
      controller.removeListener(_onTextTyped);
    }
    _form.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    final baseline = await db.captureSettingsEditBaseline();
    final settings = await db.getBillSettings();
    final series = await db.getDefaultInvoiceSeriesSettings();
    final shop = await db.getShopProfile();
    if (!mounted) return;
    _form.load(settings, series);
    for (final controller in _form.textFields) {
      controller.addListener(_onTextTyped);
    }
    setState(() {
      _shop = shop;
      _baseline = baseline;
      _settings = settings;
      _savedSettings = settings;
      _series = series;
      _savedSeries = series;
      _isLoading = false;
    });
  }

  void _onTextTyped() {
    _textDebounce?.cancel();
    _textDebounce = Timer(_typingDebounce, () {
      if (!mounted) return;
      final next = _form.applyText(_settings);
      if (mapEquals(next.toMap(), _settings.toMap())) return;
      setState(() => _settings = next);
    });
  }

  void _update(BillSettings next) => setState(() => _settings = next);

  void _updateSeries(InvoiceSeriesSettings next) {
    _form.syncPrefixFromPattern(next.resetPeriod);
    setState(() => _series = next);
  }

  bool get _isDirty {
    if (_isLoading) return false;
    final settings = _form.applyText(_settings);
    if (!mapEquals(settings.toMap(), _savedSettings.toMap()) ||
        settings.showStorelyMark != _savedSettings.showStorelyMark) {
      return true;
    }
    final saved = _savedSeries;
    final name = _form.seriesName.text.trim();
    return (name.isEmpty ? 'Default' : name) != saved.name ||
        _form.pattern.text.trim() != saved.formatTemplate ||
        _form.paddingValue != saved.sequencePadding ||
        _form.nextSequenceValue != saved.nextSequence ||
        _series.resetPeriod != saved.resetPeriod;
  }

  Future<void> _pickImage(ValueChanged<String> onPicked) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.image,
      withData: true,
    );
    final bytes = picked?.files.single.bytes;
    if (bytes == null || bytes.isEmpty || !mounted) return;
    if (bytes.length > 400 * 1024) {
      _snack(context.l10n.bsImageTooLarge);
      return;
    }
    onPicked(base64Encode(bytes));
  }

  void _pickLogo() => _pickImage(
    (data) =>
        _update(_settings.copyWith(shopLogoBase64: data, showShopLogo: true)),
  );

  void _pickSignature() => _pickImage(
    (data) => _update(
      _settings.copyWith(
        digitalSignatureBase64: data,
        showDigitalSignature: true,
      ),
    ),
  );

  void _snack(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final l10n = context.l10n;
    final problem =
        _form.patternProblem(_series.resetPeriod) ??
        _form.upiProblem(l10n) ??
        _form.nextSequenceProblem(l10n);
    if (problem != null) {
      _snack(problem);
      return;
    }
    final settings = _form.applyText(_settings);
    final series = _form.applySeries(_series);
    setState(() => _isSaving = true);
    try {
      await DatabaseHelper.instance.saveInvoiceSettings(
        settings,
        series,
        baseline: _baseline!,
      );
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      _snack(friendlyError(e));
    }
  }

  Future<void> _confirmLeave() async {
    final l10n = context.l10n;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.bsDiscardTitle),
        content: Text(l10n.bsDiscardBody),
        actions: [
          TextButton(
            key: const ValueKey('bill-settings-keep-editing'),
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.bsKeepEditing),
          ),
          FilledButton(
            key: const ValueKey('bill-settings-discard'),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.discard),
          ),
        ],
      ),
    );
    if (discard == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isDirty) {
          _confirmLeave();
        } else {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surfaceOf(context),
        appBar: AppBar(title: Text(l10n.bsTitle)),
        body: _isLoading
            ? const AppSkeletonList()
            : Column(
                children: [
                  BillPreviewPanel(
                    settings: _settings,
                    shop: _shop,
                    height: keyboardOpen ? 120 : 200,
                    sampleNumber: SimpleNumbering.preview(
                      template: _form.pattern.text.trim(),
                      padding: _form.paddingValue,
                      nextSequence: _form.nextSequenceValue ?? 1,
                    ),
                  ),
                  Divider(height: 1, color: AppColors.cardBorderOf(context)),
                  Expanded(
                    child: BillSettingsBody(
                      settings: _settings,
                      series: _series,
                      shop: _shop,
                      form: _form,
                      onChanged: _update,
                      onSeriesChanged: _updateSeries,
                      onTyped: () => setState(() {}),
                      onPickLogo: _pickLogo,
                      onPickSignature: _pickSignature,
                    ),
                  ),
                  _SaveBar(saving: _isSaving, onSave: _save),
                ],
              ),
      ),
    );
  }
}

class _SaveBar extends StatelessWidget {
  final bool saving;
  final VoidCallback onSave;

  const _SaveBar({required this.saving, required this.onSave});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        border: Border(top: BorderSide(color: AppColors.cardBorderOf(context))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('bill-settings-save'),
              onPressed: saving ? null : onSave,
              icon: saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_rounded),
              label: Text(saving ? l10n.bsSaving : l10n.bsSave),
            ),
          ),
        ),
      ),
    );
  }
}
