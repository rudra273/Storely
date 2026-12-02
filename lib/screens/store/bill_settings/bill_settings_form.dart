import 'package:flutter/widgets.dart';

import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../models/invoice_numbering.dart';
import '../../../utils/upi.dart';
import 'simple_numbering.dart';

/// The typed fields of Bill Settings and how they fold into the saved
/// [BillSettings] / [InvoiceSeriesSettings]. Owns (and disposes) every
/// text controller of the screen.
class BillSettingsForm {
  final title = TextEditingController();
  final footer = TextEditingController();
  final terms = TextEditingController();
  final upi = TextEditingController();
  final bank = TextEditingController();
  final prefix = TextEditingController();
  final nextSequence = TextEditingController();
  final pattern = TextEditingController();
  final padding = TextEditingController();
  final seriesName = TextEditingController();

  List<TextEditingController> get textFields => [
    title,
    footer,
    terms,
    upi,
    bank,
  ];

  void load(BillSettings settings, InvoiceSeriesSettings series) {
    title.text = settings.invoiceTitle;
    footer.text = settings.footerText;
    terms.text = settings.termsText;
    upi.text = settings.upiId;
    bank.text = settings.bankDetails;
    pattern.text = series.formatTemplate;
    padding.text = series.sequencePadding.toString();
    nextSequence.text = series.nextSequence.toString();
    seriesName.text = series.name;
    prefix.text =
        SimpleNumbering.prefixOf(series.formatTemplate, series.resetPeriod) ??
        '';
  }

  void dispose() {
    for (final controller in [
      title,
      footer,
      terms,
      upi,
      bank,
      prefix,
      nextSequence,
      pattern,
      padding,
      seriesName,
    ]) {
      controller.dispose();
    }
  }

  /// [settings] with the typed text applied.
  BillSettings applyText(BillSettings settings) => settings.copyWith(
    invoiceTitle: title.text,
    footerText: footer.text,
    termsText: terms.text,
    upiId: upi.text.trim(),
    bankDetails: bank.text,
  );

  int get paddingValue =>
      (int.tryParse(padding.text.trim()) ?? InvoiceNumbering.defaultPadding)
          .clamp(1, 8);

  int? get nextSequenceValue => int.tryParse(nextSequence.text.trim());

  /// [series] with the typed numbering applied (call only when valid).
  InvoiceSeriesSettings applySeries(InvoiceSeriesSettings series) {
    final name = seriesName.text.trim();
    return series.copyWith(
      name: name.isEmpty ? 'Default' : name,
      formatTemplate: pattern.text.trim(),
      sequencePadding: paddingValue,
      nextSequence: nextSequenceValue ?? series.nextSequence,
    );
  }

  /// Typing a prefix in the simple card rewrites the pattern.
  void syncPatternFromPrefix() {
    pattern.text = SimpleNumbering.template(prefix.text);
  }

  /// Editing the pattern under Advanced keeps the simple prefix in step.
  void syncPrefixFromPattern(String resetPeriod) {
    final next = SimpleNumbering.prefixOf(pattern.text, resetPeriod);
    if (next != null && next != prefix.text) prefix.text = next;
  }

  String? patternProblem(String resetPeriod) => InvoiceNumbering.validate(
    template: pattern.text.trim(),
    padding: paddingValue,
    resetPeriod: resetPeriod,
  );

  String? prefixProblem(AppLocalizations l10n, String resetPeriod) {
    if (!SimpleNumbering.isValidPrefix(prefix.text)) {
      return l10n.bsPrefixChars;
    }
    return patternProblem(resetPeriod);
  }

  String? nextSequenceProblem(AppLocalizations l10n) {
    final value = nextSequenceValue;
    return value == null || value < 1 ? l10n.bsNextNumberProblem : null;
  }

  String? upiProblem(AppLocalizations l10n) {
    final value = upi.text.trim();
    return value.isEmpty || Upi.isValidId(value) ? null : l10n.bsUpiProblem;
  }
}
