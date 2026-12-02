import '../../../models/invoice_numbering.dart';

/// The simple invoice-number form shown in Bill Settings: `PREFIX/{FY}/{SEQ}`
/// with the financial year added automatically. It only maps the prefix and
/// the yearly-reset switch to and from the series pattern; numbering itself
/// stays in [InvoiceNumbering]. Any other pattern is "custom" and is edited
/// under Advanced.
class SimpleNumbering {
  const SimpleNumbering._();

  static const resetEveryYear = 'financial_year';
  static const resetNever = 'never';

  static final _simple = RegExp(r'^(?:([A-Za-z0-9-]+)/)?\{FY\}/\{SEQ\}$');
  static final _prefixChars = RegExp(r'^[A-Za-z0-9-]*$');

  /// The prefix of a simple pattern ('' for none), or null when the pattern
  /// or its reset period can't be shown in the simple form.
  static String? prefixOf(String template, String resetPeriod) {
    if (resetPeriod != resetEveryYear && resetPeriod != resetNever) {
      return null;
    }
    final match = _simple.firstMatch(template.trim());
    if (match == null) return null;
    return match.group(1) ?? '';
  }

  /// The series pattern for [prefix].
  static String template(String prefix) {
    final clean = prefix.trim();
    return clean.isEmpty ? '{FY}/{SEQ}' : '$clean/{FY}/{SEQ}';
  }

  static String resetPeriod({required bool everyYear}) =>
      everyYear ? resetEveryYear : resetNever;

  /// Whether [prefix] uses only characters a GST invoice number allows
  /// (the slash is added by the pattern).
  static bool isValidPrefix(String prefix) =>
      _prefixChars.hasMatch(prefix.trim());

  /// The next number the series will issue on this device's first letter
  /// (another device's letter, if any, is added when the bill is saved).
  static String preview({
    required String template,
    required int padding,
    required int nextSequence,
    DateTime? date,
  }) => InvoiceNumbering.format(
    template: template,
    date: date ?? DateTime.now(),
    sequence: nextSequence < 1 ? 1 : nextSequence,
    padding: padding,
    deviceCode: '',
  );
}
