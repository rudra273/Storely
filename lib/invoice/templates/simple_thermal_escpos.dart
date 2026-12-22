import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';

import '../../services/thermal/receipt_builder.dart';
import '../invoice_view.dart';
import 'invoice_template.dart';
import 'storely_mark.dart';

/// The Simple receipt as ESC/POS text-mode bytes.
///
/// Printer code pages are Latin-only, so text mode prints "Rs." for the
/// rupee sign; receipts with Hindi or other non-Latin text are printed as an
/// image of the receipt PDF instead (see [ReceiptBuilder.needsImageMode]).
List<int> simpleEscPosReceipt(
  InvoiceView view,
  ThermalSpec spec,
  CapabilityProfile profile,
) {
  final r = view.receipt;
  final gen = Generator(spec.paper.size, profile);
  final bytes = <int>[...gen.reset()];
  String money(num v) => 'Rs.${v.toStringAsFixed(2)}';
  void kv(String label, String value, {bool bold = false}) {
    bytes.addAll(
      gen.row([
        PosColumn(
          text: label,
          width: 7,
          styles: PosStyles(bold: bold),
        ),
        PosColumn(
          text: value,
          width: 5,
          styles: PosStyles(align: PosAlign.right, bold: bold),
        ),
      ]),
    );
  }

  void centered(String text, {bool bold = false}) => bytes.addAll(
    gen.text(
      text,
      styles: PosStyles(align: PosAlign.center, bold: bold),
    ),
  );

  // Header (a labelled copy says which copy it is first)
  if (view.copyLabel != null) {
    centered(view.copyLabel!, bold: true);
    bytes.addAll(gen.feed(1));
  }
  bytes.addAll(
    gen.text(
      _latin(view.shopName),
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    ),
  );
  for (final line in r.shopLines) {
    centered(_latin(line));
  }
  bytes.addAll(gen.hr());
  centered(r.title, bold: true);
  if (r.isVoid) {
    final reason = r.voidReason!;
    centered(
      _latin(reason.isEmpty ? '*** VOID ***' : '*** VOID: $reason ***'),
      bold: true,
    );
  }
  bytes.addAll(gen.text('No: ${view.rawNumber}'));
  if (view.document.againstNumber != null) {
    bytes.addAll(gen.text('Against: ${view.document.againstNumber}'));
  }
  bytes.addAll(gen.text(view.dateText));
  if (r.hasGst) bytes.addAll(gen.text(r.taxModeText));
  if (r.customerName.trim().isNotEmpty) {
    bytes.addAll(gen.text('Customer: ${_latin(r.customerName)}'));
  }
  bytes.addAll(gen.hr());

  // Items: name on its own line, then qty x rate and amount.
  for (final item in r.lines) {
    bytes.addAll(
      gen.text(_latin(item.name), styles: const PosStyles(bold: true)),
    );
    bytes.addAll(
      gen.row([
        PosColumn(
          text:
              '  ${item.quantity} ${item.unit} x ${item.price.toStringAsFixed(2)}',
          width: 8,
        ),
        PosColumn(
          text: item.amount.toStringAsFixed(2),
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]),
    );
    if (item.discount != null) {
      bytes.addAll(gen.text('  Disc: ${money(item.discount!)}'));
    }
  }
  bytes.addAll(gen.hr());

  // Totals
  for (final line in r.taxLines) {
    kv(line.label, money(line.amount));
  }
  final discount = r.discount;
  if (discount != null) {
    final label = discount.amountOff != null
        ? 'Disc (${money(discount.amountOff!)} off)'
        : discount.percent != null
        ? 'Discount (${discount.percent!.toStringAsFixed(0)}%)'
        : 'Discount';
    kv(label, '-${money(discount.amount)}');
  }
  bytes.addAll(
    gen.row([
      PosColumn(
        text: 'TOTAL',
        width: 5,
        styles: const PosStyles(bold: true, height: PosTextSize.size2),
      ),
      PosColumn(
        text: money(r.total),
        width: 7,
        styles: const PosStyles(
          bold: true,
          align: PosAlign.right,
          height: PosTextSize.size2,
        ),
      ),
    ]),
  );
  bytes.addAll(gen.text('Items: ${r.itemCount}'));
  if (r.mrpSaved != null) {
    centered('You saved ${money(r.mrpSaved!)} on MRP', bold: true);
  }

  // Payment
  for (final line in r.paymentLines) {
    kv(line.label, money(line.amount), bold: line.bold);
  }
  final upi = r.upi;
  if (upi != null) {
    bytes.addAll(gen.feed(1));
    bytes.addAll(
      gen.qrcode(
        upi.link,
        size: spec.paper == ReceiptPaper.mm58 ? QRSize.size5 : QRSize.size6,
      ),
    );
    centered('Scan to pay ${money(upi.amount)}', bold: true);
    centered(upi.upiId);
  }

  // Notes & Footer
  if (view.notes != null) {
    bytes.addAll(gen.hr());
    bytes.addAll(gen.text('Notes: ${_latin(view.notes!)}'));
  }
  final footer = [?view.footerText, ?view.termsText];
  if (footer.isNotEmpty) bytes.addAll(gen.hr());
  for (final line in footer) {
    centered(_latin(line));
  }
  if (view.storelyMark) centered(storelyMarkText);
  bytes.addAll(gen.feed(3));
  bytes.addAll(gen.cut());
  return bytes;
}

/// Text mode prints Latin only; anything else (e.g. ₹, Hindi) becomes a
/// close ASCII stand-in or '?', which needsImageMode avoids for names.
String _latin(String text) => String.fromCharCodes(
  text.replaceAll('₹', 'Rs.').runes.map((r) => r > 0xFF ? 0x3F : r),
);
