import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../invoice_view.dart';
import 'invoice_template.dart';

/// The small logo and "by Storely" at the foot of every invoice. Premium
/// shops can turn it off in Bill Settings ([InvoiceView.storelyMark]).
const storelyMarkText = 'by Storely';

/// The approved app icon (docs/android-logo.md) in flat colours, as vectors
/// so it stays sharp in print. storelyapi draws the same one
/// (`app/domains/billing/storely_mark.py`).
const storelyMarkSvg =
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">'
    '<rect width="1024" height="1024" rx="230" fill="#FFC21A"/>'
    '<rect x="214" y="376" width="596" height="423" rx="67" fill="#FFF1C2"/>'
    '<path fill="#16171B" d="M397 515h104v104h-104z M523 515h104v104h-104z '
    'M397 641h104v104h-104z M523 641h52v52h-52z M575 693h52v52h-52z"/>'
    '<path fill="#FFF1C2" d="M431 549h36v36h-36z M557 549h36v36h-36z '
    'M431 675h36v36h-36z"/>'
    '<path fill="#16171B" d="M299 222h426q27 0 39 24l77 143v19a66 66 0 0 1-132 '
    '0 66 66 0 0 1-132 0 65 65 0 0 1-130 0 66 66 0 0 1-132 0 66 66 0 0 1-132 '
    '0v-19l77-143q12-24 39-24z"/>'
    '<path fill="#FFFFFF" d="M363 222h94l-10 167v19a66 66 0 0 1-132 0v-19z '
    'M567 222h94l48 167v19a66 66 0 0 1-132 0v-19z"/>'
    '</svg>';

/// Logo and text on one centred line, [size] points tall.
pw.Widget storelyMark(double size, {PdfColor color = PdfColors.grey700}) =>
    pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.center,
      children: [
        pw.SizedBox(
          width: size,
          height: size,
          child: pw.SvgImage(svg: storelyMarkSvg),
        ),
        pw.SizedBox(width: size * 0.35),
        pw.Text(
          storelyMarkText,
          style: pw.TextStyle(fontSize: size * 0.72, color: color),
        ),
      ],
    );

const _footerHeight = 13.0;

/// Printers cannot reach the last few millimetres of a sheet.
const _minBottomMargin = 10.0;

/// The margins of a page whose sides are [side]: the mark sits inside the
/// bottom margin, so it does not push the bill onto another page.
pw.EdgeInsets pageMargins(InvoiceView view, double side) {
  if (!view.storelyMark) return pw.EdgeInsets.all(side);
  final bottom = side - _footerHeight;
  return pw.EdgeInsets.fromLTRB(
    side,
    side,
    side,
    bottom < _minBottomMargin ? _minBottomMargin : bottom,
  );
}

/// The foot of every page, or null when the shop hides the mark.
pw.Widget Function(pw.Context)? pageFooter(InvoiceView view, PageSpec spec) =>
    view.storelyMark
    ? (_) => pw.SizedBox(
        height: _footerHeight,
        child: pw.Align(
          alignment: pw.Alignment.bottomCenter,
          child: storelyMark(spec.compact ? 8 : 9),
        ),
      )
    : null;
