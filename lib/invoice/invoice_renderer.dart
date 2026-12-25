import 'dart:typed_data';

import 'package:pdf/widgets.dart' as pw;

import '../services/thermal/receipt_builder.dart';
import '../utils/pdf_theme.dart';
import 'invoice_view.dart';
import 'templates/invoice_template.dart';
import 'templates/template_registry.dart';

/// Turns an [InvoiceView] into PDF bytes with the template its settings
/// chose (falling back to Classic / Simple for unknown ids).
class InvoiceRenderer {
  const InvoiceRenderer._();

  /// [fonts] (from [storelyPdfFonts]) lets this run in a background
  /// isolate; without them the fonts are loaded from the asset bundle.
  static Future<Uint8List> render(InvoiceView view, {StorelyPdfFonts? fonts}) {
    final receiptPaper = view.paper.receiptPaper;
    if (receiptPaper != null) {
      return renderReceipt(view, receiptPaper, fonts: fonts);
    }
    return renderPage(
      view,
      InvoiceTemplates.page(view.style.pageTemplateId),
      fonts: fonts,
    );
  }

  static Future<pw.ThemeData> _theme(StorelyPdfFonts? fonts) async =>
      fonts == null ? await storelyPdfTheme() : storelyPdfThemeFrom(fonts);

  /// An A4/A5 invoice (A4 unless the view's paper is A5), one copy after
  /// another (see [InvoiceView.copies]), each with its label on top.
  static Future<Uint8List> renderPage(
    InvoiceView view,
    PageTemplate template, {
    StorelyPdfFonts? fonts,
  }) async {
    final pdf = pw.Document(
      title: view.number,
      author: view.shopName,
      theme: await _theme(fonts),
    );
    final spec = PageSpec.of(view.paper);
    final theme = InvoiceTheme.of(view);
    for (final label in view.copies) {
      pdf.addPage(template.buildPage(view.forCopy(label), spec, theme));
    }
    return pdf.save();
  }

  /// Many invoices one after another in a single A4 (or A5) file.
  static Future<Uint8List> renderBook(
    List<InvoiceView> views, {
    required String title,
    StorelyPdfFonts? fonts,
  }) async {
    final pdf = pw.Document(title: title, theme: await _theme(fonts));
    for (final view in views) {
      pdf.addPage(
        InvoiceTemplates.page(
          view.style.pageTemplateId,
        ).buildPage(view, PageSpec.of(view.paper), InvoiceTheme.of(view)),
      );
    }
    return pdf.save();
  }

  /// A receipt-width PDF page per copy (shared, previewed, or rasterised
  /// for printing).
  static Future<Uint8List> renderReceipt(
    InvoiceView view,
    ReceiptPaper paper, {
    ThermalTemplate? template,
    StorelyPdfFonts? fonts,
  }) async {
    final thermal =
        template ?? InvoiceTemplates.thermal(view.style.thermalTemplateId);
    final doc = pw.Document(theme: await _theme(fonts));
    for (final label in view.copies) {
      doc.addPage(
        thermal.buildPage(view.forCopy(label), ThermalSpec.of(paper)),
      );
    }
    return doc.save();
  }
}
