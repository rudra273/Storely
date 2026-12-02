import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';

import '../models/bill.dart';
import '../utils/money.dart';

/// Small formatting and cleaning helpers shared by the invoice view builders.
/// Templates never call these; they read the strings already in the view.
class InvoiceFormat {
  const InvoiceFormat._();

  static String money(double value) => rupees(value);

  static String longDate(DateTime at) =>
      DateFormat('dd MMM yyyy, hh:mm a').format(at);

  static String shortDate(DateTime at) =>
      DateFormat('dd MMM yy, hh:mm a').format(at);

  /// '18%', '2.50%', or '-' when there is no rate.
  static String taxRate(double? percent) {
    if (percent == null || percent <= 0) return '-';
    final isWhole = percent == percent.roundToDouble();
    return '${percent.toStringAsFixed(isWhole ? 0 : 2)}%';
  }

  /// The number printed on the document. Device-local numbers read 'Bill #id'.
  static String displayNumber(Bill bill) {
    if (bill.billNumber.startsWith('SHOP-LOCAL-')) {
      return 'Bill #${bill.id ?? ''}';
    }
    return bill.billNumber.isNotEmpty
        ? bill.billNumber
        : 'Bill #${bill.id ?? ''}';
  }

  /// Receipt quantity: whole numbers plain, fractions to 3 places.
  static String receiptQuantity(double q) =>
      q == q.roundToDouble() ? q.toStringAsFixed(0) : q.toStringAsFixed(3);

  static String? cleanText(String? value) {
    final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), ' ');
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  static String? cleanGstin(String? value) {
    final trimmed = value?.trim().replaceAll(RegExp(r'\s+'), '').toUpperCase();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  /// Two-digit GST state code from a state code or a GSTIN.
  static String? cleanStateCode(String? value) {
    final digits = value?.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits == null || digits.isEmpty) return null;
    return digits.padLeft(2, '0').substring(0, 2);
  }

  /// Decoded image bytes when [base64Value] holds an image the PDF can embed
  /// (same check the pdf package's MemoryImage makes), else null.
  static Uint8List? image(String? base64Value) {
    final value = base64Value?.trim();
    if (value == null || value.isEmpty) return null;
    try {
      final bytes = base64Decode(value);
      final decoder = img.findDecoderForData(bytes);
      if (decoder == null) return null;
      if (decoder is! img.JpegDecoder && decoder.startDecode(bytes) == null) {
        return null;
      }
      return bytes;
    } catch (_) {
      return null;
    }
  }
}
