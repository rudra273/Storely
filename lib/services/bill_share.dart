import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../db/database_helper.dart';
import '../invoice/invoice_view.dart';
import '../invoice/templates/invoice_template.dart';
import '../l10n/l10n.dart';
import '../models/bill.dart';
import '../models/bill_settings.dart';
import '../models/checkout_settlement.dart';
import '../models/invoice_options.dart';
import '../models/shop_profile.dart';
import '../utils/bill_pdf_generator.dart';
import '../utils/money.dart';

/// Sharing a bill as a PDF, WhatsApp-ready PNG image, or formatted text
/// through the system share sheet, using the shop's current invoice settings.
class BillShare {
  /// The bill's invoice PDF, exactly as shared and printed: saved Bill
  /// Settings, with checkout's one-off [options] and [paperSizeOverride]
  /// on top.
  static Future<Uint8List> pdfBytes(
    Bill bill, {
    String? paperSizeOverride,
    InvoiceOptions? options,
  }) async => (await _renderPdf(
    bill,
    paperSizeOverride: paperSizeOverride,
    options: options,
  )).bytes;

  static Future<({Uint8List bytes, InvoicePaper paper})> _renderPdf(
    Bill bill, {
    String? paperSizeOverride,
    InvoiceOptions? options,
  }) async {
    final db = DatabaseHelper.instance;
    final saved = await db.getBillSettings();
    final settings = options?.applyTo(saved) ?? saved;
    final paper = paperSizeOverride ?? settings.paperSize;
    final bytes = await BillPdfGenerator.generate(
      bill: bill,
      shop: await db.getShopProfile(),
      settings: settings,
      paperSizeOverride: paper,
    );
    return (bytes: bytes, paper: InvoicePaper.parse(paper));
  }

  static Future<void> sharePdf(
    Bill bill, {
    String? paperSizeOverride,
    InvoiceOptions? options,
  }) async {
    final bytes = await pdfBytes(
      bill,
      paperSizeOverride: paperSizeOverride,
      options: options,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: BillPdfGenerator.filename(bill),
    );
  }

  /// The print job's name: the bill number, else the PDF file name.
  static String printJobName(Bill bill) => bill.billNumber.trim().isNotEmpty
      ? bill.billNumber.trim()
      : BillPdfGenerator.filename(bill).replaceAll(RegExp(r'\.pdf$'), '');

  /// Opens Android's print dialog (an A4/A5 printer, or Save as PDF) with
  /// the same PDF as [sharePdf]; every copy is its own page.
  static Future<void> printPdf(
    Bill bill, {
    String? paperSizeOverride,
    InvoiceOptions? options,
  }) async {
    final document = await _renderPdf(
      bill,
      paperSizeOverride: paperSizeOverride,
      options: options,
    );
    await Printing.layoutPdf(
      name: printJobName(bill),
      format: PageSpec.of(document.paper).format,
      onLayout: (_) async => document.bytes,
    );
  }

  /// Rasterizes the generated invoice PDF to PNG and opens the system share
  /// sheet (ideal for quick WhatsApp image sharing).
  static Future<void> shareImage(
    Bill bill, {
    String? paperSizeOverride,
    InvoiceOptions? options,
  }) async {
    final bytes = await pdfBytes(
      bill,
      paperSizeOverride: paperSizeOverride,
      options: options,
    );
    final page = await Printing.raster(bytes, dpi: 200).first;
    final png = await page.toPng();
    final baseName = BillPdfGenerator.filename(
      bill,
    ).replaceAll(RegExp(r'\.pdf$'), '');
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(png, name: '$baseName.png', mimeType: 'image/png'),
        ],
        title: 'Invoice ${bill.billNumber}',
      ),
    );
  }

  /// Plain-text WhatsApp summary aligned with Web `shareMessage` + E03.3 controls.
  static String buildWhatsAppMessage(Bill bill, ShopProfile? shop) {
    final displayId =
        bill.billNumber.isNotEmpty && !bill.billNumber.startsWith('SHOP-LOCAL-')
        ? bill.billNumber
        : 'Bill #${bill.id ?? ''}';
    final buffer = StringBuffer()..writeln(shop?.name ?? 'Storely');
    if (bill.isCancelled) {
      final reason = (bill.cancelReason ?? '').trim();
      buffer.writeln(
        reason.isEmpty ? 'VOID $displayId' : 'VOID $displayId ($reason)',
      );
    } else {
      buffer.writeln(displayId);
    }
    buffer
      ..writeln('Customer: ${bill.customerName}')
      ..writeln(
        'Date: ${DateFormat('dd MMM yyyy, hh:mm a').format(bill.createdAt)}',
      );
    if (shop?.gstin != null && shop!.gstin!.trim().isNotEmpty) {
      buffer.writeln('GSTIN: ${shop.gstin}');
    }
    if ((shop?.fullAddress ?? '').trim().isNotEmpty) {
      buffer.writeln(shop!.fullAddress);
    }
    buffer
      ..writeln('')
      ..writeln('Items:');
    for (final item in bill.items) {
      final discNote = item.discountAmount > 0.005
          ? ' (Disc: ${rupees(item.discountAmount)})'
          : '';
      buffer.writeln(
        '- ${item.productName} ${item.quantityLabel} x ${item.priceLabel}: '
        '${rupees(item.subtotal)}$discNote',
      );
    }
    buffer
      ..writeln('')
      ..writeln('Subtotal: ${rupees(bill.subtotalAmount)}');
    if (bill.discountAmount > 0.005) {
      final discLabel =
          bill.discountMode == Bill.discountModeAmount && bill.discountValue > 0
          ? 'Discount (${rupees(bill.discountValue)} off)'
          : 'Discount (${bill.discountPercent.toStringAsFixed(bill.discountPercent == bill.discountPercent.roundToDouble() ? 0 : 2)}%)';
      buffer.writeln('$discLabel: -${rupees(bill.discountAmount)}');
    }
    if (bill.roundOffAmount.abs() > 0.004) {
      buffer.writeln('Round off: ${signedRupees(bill.roundOffAmount)}');
    }
    buffer.writeln('Total: ${rupees(bill.totalAmount)}');
    if (bill.isCancelled) {
      buffer.writeln('Status: Voided');
    } else {
      buffer
        ..writeln('Paid: ${rupees(bill.paidAmount)}')
        ..writeln('Balance: ${rupees(bill.balanceDue)}');
      if (bill.paidAmount > 0.005) {
        buffer.writeln('Payment: ${paymentMethodLabel(bill.paymentMethod)}');
      }
    }
    final notes = (bill.notes ?? '').trim();
    if (notes.isNotEmpty) {
      buffer.writeln('Notes: $notes');
    }
    return buffer.toString();
  }

  /// Unified share chooser (PDF / Image / WhatsApp text) with optional paper
  /// override. [options] are checkout's one-off choices for this bill.
  static Future<void> showShareSheet(
    BuildContext context,
    Bill bill, {
    VoidCallback? onWhatsApp,
    InvoiceOptions? options,
  }) async {
    final settings = await DatabaseHelper.instance.getBillSettings();
    if (!context.mounted) return;
    String paper = options?.paperSize ?? settings.paperSize;
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  bill.billNumber.isNotEmpty
                      ? sheetContext.l10n.shareNamedBill(bill.billNumber)
                      : sheetContext.l10n.shareInvoice,
                  style: Theme.of(sheetContext).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: BillSettings.paperA4,
                      label: Text('A4'),
                    ),
                    ButtonSegment(
                      value: BillSettings.paperA5,
                      label: Text('A5'),
                    ),
                    ButtonSegment(
                      value: BillSettings.paper80mm,
                      label: Text('80 mm'),
                    ),
                    ButtonSegment(
                      value: BillSettings.paper58mm,
                      label: Text('58 mm'),
                    ),
                  ],
                  selected: {paper},
                  showSelectedIcon: false,
                  onSelectionChanged: (v) =>
                      setSheetState(() => paper = v.first),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Icon(Icons.picture_as_pdf_outlined),
                  title: Text(sheetContext.l10n.shareAsPdf),
                  subtitle: Text(
                    sheetContext.l10n.sharePaperFormat(
                      BillSettings.paperLabel(paper),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    final failed = context.l10n.actionFailed;
                    sharePdf(
                      bill,
                      paperSizeOverride: paper,
                      options: options,
                    ).catchError((Object _) {
                      messenger?.showSnackBar(SnackBar(content: Text(failed)));
                    });
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.image_outlined),
                  title: Text(sheetContext.l10n.shareAsImage),
                  subtitle: Text('PNG · ${BillSettings.paperLabel(paper)}'),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    final failed = context.l10n.actionFailed;
                    shareImage(
                      bill,
                      paperSizeOverride: paper,
                      options: options,
                    ).catchError((Object _) {
                      messenger?.showSnackBar(SnackBar(content: Text(failed)));
                    });
                  },
                ),
                ListTile(
                  key: const ValueKey('bill-share-print'),
                  leading: const Icon(Icons.print_outlined),
                  title: Text(sheetContext.l10n.printDialogAction),
                  subtitle: Text(
                    '${sheetContext.l10n.printDialogHint} · '
                    '${BillSettings.paperLabel(paper)}',
                  ),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    final messenger = ScaffoldMessenger.maybeOf(context);
                    final failed = context.l10n.printDialogFailed;
                    printPdf(
                      bill,
                      paperSizeOverride: paper,
                      options: options,
                    ).catchError((Object _) {
                      messenger?.showSnackBar(SnackBar(content: Text(failed)));
                    });
                  },
                ),
                if (onWhatsApp != null)
                  ListTile(
                    leading: const Icon(Icons.chat_outlined),
                    title: Text(sheetContext.l10n.shareWhatsAppSummary),
                    onTap: () {
                      Navigator.pop(sheetContext);
                      onWhatsApp();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
