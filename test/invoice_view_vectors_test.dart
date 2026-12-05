// Shared invoice view vectors (docs/invoice_view_vectors.json): stored bill,
// shop and bill-settings rows in, the resolved InvoiceView out. The API
// (storelyapi tests/fixtures/invoice_view_vectors.json) checks its own
// builder against the same file, so a bill reads the same on the phone, the
// server PDF and the web. Contract: docs/invoice_view_contract.md.
//
// Check (default): fails when the phone's InvoiceView no longer matches the
// committed vectors. Regenerate after an intended change, review the diff and
// copy the file to storelyapi:
//   STORELY_WRITE_INVOICE_VECTORS=1 flutter test test/invoice_view_vectors_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:storely/invoice/invoice_view.dart';
import 'package:storely/invoice/sample_invoice.dart';
import 'package:storely/models/bill.dart';
import 'package:storely/models/bill_settings.dart';
import 'package:storely/models/shop_profile.dart';

import 'support/invoice_baseline_samples.dart';
import 'support/invoice_template_samples.dart';

const _path = 'docs/invoice_view_vectors.json';

/// One vector before it is turned into stored rows.
class _Case {
  final String name;
  final String covers;
  final Bill bill;
  final ShopProfile? shop;
  final BillSettings settings;
  final String? paper;
  final int? copies;

  const _Case(
    this.name,
    this.covers,
    this.bill,
    this.shop,
    this.settings, {
    this.paper,
    this.copies,
  });
}

List<_Case> _cases() {
  final base = {for (final c in invoiceBaselineCases()) c.name: c};
  final tpl = templateCases();
  _Case from(String name, String covers, InvoiceBaselineCase c) =>
      _Case(name, covers, c.bill, c.shop, c.settings);
  final gst = base['gst_intra_default']!;
  return [
    from(
      'gst_intra_full',
      'GST intra-state, CGST+SGST, line + bill discounts, MRP, logo, '
          'signature, UPI QR, bank, terms, notes',
      base['gst_intra_full']!,
    ),
    from(
      'gst_intra_default',
      'GST intra-state with default settings',
      gst,
    ),
    from(
      'gst_intra_hidden',
      'show/hide flags switched off',
      base['gst_intra_hidden']!,
    ),
    from(
      'gst_no_breakdown',
      'GST bill with the GST breakdown hidden',
      base['gst_no_breakdown']!,
    ),
    from(
      'igst_b2b',
      'IGST inter-state B2B, legal/trade names, cess, exclusive tax, '
          'amount discount, negative round off',
      base['igst_b2b']!,
    ),
    from(
      'igst_b2b_names_hidden',
      'B2B with legal/trade name, GSTIN and place of supply hidden',
      base['igst_b2b_names_hidden']!,
    ),
    from(
      'non_gst',
      'non-GST bill, unregistered shop, fractional qty, round off',
      base['non_gst']!,
    ),
    from(
      'non_gst_no_shop',
      'non-GST bill with no shop profile and default settings',
      base['non_gst_default']!,
    ),
    from(
      'composition',
      'composition shop: BILL OF SUPPLY with the Rule 49 legend',
      base['composition']!,
    ),
    from(
      'custom_title',
      'custom invoice title and footer',
      base['custom_title']!,
    ),
    from(
      'credit_adjusted',
      'credit note adjusted against the invoice (printed positive)',
      base['credit_adjusted']!,
    ),
    from(
      'credit_refund',
      'credit note refunded in cash',
      base['credit_refund']!,
    ),
    from('void', 'cancelled bill with a reason', base['void']!),
    from('hindi', 'Devanagari names and notes', base['hindi']!),
    from(
      'cess_exclusive',
      'GST + cess, tax-exclusive line',
      tpl['cess']!,
    ),
    _Case(
      'sample_b2b',
      'the settings-preview sample: B2B, MRP saving, line discounts',
      SampleInvoice.bill(),
      SampleInvoice.shop(),
      BillSettings(upiId: 'sharma@okaxis'),
    ),
    _Case(
      'copies_labelled',
      '3 labelled copies, Advanced GST template, navy theme',
      gst.bill,
      gst.shop,
      gst.settings.copyWith(
        printCopies: 3,
        copyLabels: true,
        invoiceTemplate: 'advanced_gst',
        themeColor: '#1F3A5F',
      ),
    ),
    _Case(
      'copies_unlabelled',
      '2 copies with copy labels off',
      gst.bill,
      gst.shop,
      gst.settings.copyWith(printCopies: 2, copyLabels: false),
    ),
    _Case(
      'copies_override',
      'copies asked for per print (3) over the saved setting (1)',
      gst.bill,
      gst.shop,
      gst.settings,
      copies: 3,
    ),
    _Case(
      'a5_thermal_style',
      'A5 paper asked for per print, advanced thermal style saved',
      gst.bill,
      gst.shop,
      gst.settings.copyWith(thermalTemplate: 'advanced', themeColor: '#2e7d32'),
      paper: 'a5',
    ),
    _Case(
      'thermal_80mm',
      '80mm paper from the saved setting, compact thermal style',
      base['igst_b2b']!.bill,
      base['igst_b2b']!.shop,
      base['igst_b2b']!.settings.copyWith(
        paperSize: BillSettings.paper80mm,
        thermalTemplate: 'compact',
      ),
    ),
    _Case(
      'store_profile_address',
      'store address from street, city, pincode and state, plus PAN',
      gst.bill,
      _profileShop(gst.shop!),
      gst.settings,
    ),
    _Case(
      'store_profile_thermal',
      'store full address on an 80mm receipt',
      gst.bill,
      _profileShop(gst.shop!),
      gst.settings.copyWith(paperSize: BillSettings.paper80mm),
    ),
  ];
}

/// [shop] with the full store profile filled in.
ShopProfile _profileShop(ShopProfile shop) => ShopProfile(
  uuid: shop.uuid,
  name: shop.name,
  phone: shop.phone,
  email: shop.email,
  gstin: shop.gstin,
  address: '  14   Market Road ',
  city: 'Pune',
  pincode: '411001',
  stateCode: '27',
  pan: 'aaaaa0000a',
  businessTypes: const [BusinessType.retailer],
  industryType: 'hardware',
  tcsEnabled: true,
  extraDetails: const [ShopExtraDetail('MSME', 'UDYAM-MH-01-0000001')],
  gstScheme: shop.gstScheme,
  createdAt: shop.createdAt,
  updatedAt: shop.updatedAt,
);

// ───────────────────────── input rows ─────────────────────────

Map<String, dynamic> _row(Map<String, dynamic> map, Set<String> drop) => {
  for (final e in map.entries)
    if (!drop.contains(e.key)) e.key: e.value,
};

const _localIds = {'id', 'bill_id', 'customer_id', 'product_id'};

Map<String, dynamic> _input(_Case c) {
  final shop = c.shop;
  return {
    'bill': _row(c.bill.toMap(), _localIds),
    'items': [for (final i in c.bill.items) _row(i.toMap(0), _localIds)],
    'shop': shop == null ? null : _row(shop.toMap(), _localIds),
    'gst_scheme': shop?.gstScheme,
    'settings': _row(c.settings.toMap(), _localIds),
    'paper': c.paper,
    'copies': c.copies,
  };
}

/// The view built from the stored rows, exactly as the API receives them.
InvoiceView _build(Map<String, dynamic> input) {
  final bill = Bill.fromMap(input['bill'] as Map<String, dynamic>, [
    for (final i in input['items'] as List)
      BillItem.fromMap(i as Map<String, dynamic>),
  ]);
  final shopRow = input['shop'] as Map<String, dynamic>?;
  return InvoiceView.build(
    bill: bill,
    shop: shopRow == null
        ? null
        : ShopProfile.fromMap(
            shopRow,
            gstScheme: input['gst_scheme'] as String?,
          ),
    settings: BillSettings.fromMap(input['settings'] as Map<String, dynamic>),
    paper: input['paper'] == null
        ? null
        : InvoicePaper.parse(input['paper'] as String),
    copies: input['copies'] as int?,
  );
}

// ───────────────────────── view JSON ─────────────────────────

String _snake(String camel) => camel.replaceAllMapped(
  RegExp(r'[A-Z]'),
  (m) => '_${m[0]!.toLowerCase()}',
);

String _amount(double value) {
  final text = value.toStringAsFixed(2);
  return text == '-0.00' ? '0.00' : text;
}

String? _optAmount(double? value) => value == null ? null : _amount(value);

String? _hex(int? rgb) => rgb == null
    ? null
    : '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';

Map<String, dynamic>? _party(InvoiceParty? p) => p == null
    ? null
    : {'heading': p.heading, 'lines': p.lines, 'has_name': p.hasName};

Map<String, dynamic> _column(InvoiceColumn c) => {
  'kind': _snake(c.kind.name),
  'label': c.label,
};

Map<String, dynamic> _json(InvoiceView v) {
  final r = v.receipt;
  final upi = v.payment.upi;
  return {
    'document': {
      'type': _snake(v.document.type.name),
      'title': v.document.title,
      'number_label': v.document.numberLabel,
      'legend': v.document.legend,
      'against_number': v.document.againstNumber,
      'shows_balance': v.document.showsBalance,
      'shows_mrp_saving': v.document.showsMrpSaving,
    },
    'paper': v.paper.setting,
    'style': {
      'page_template': v.style.pageTemplateId,
      'thermal_template': v.style.thermalTemplateId,
      'theme_color': _hex(v.style.accentColor),
    },
    'number': v.number,
    'raw_number': v.rawNumber,
    'date_text': v.dateText,
    'date_text_short': v.dateTextShort,
    'shop_name': v.shopName,
    'show_title': v.showTitle,
    'has_logo': v.logo != null,
    'has_signature': v.signature != null,
    'seller': _party(v.seller),
    'buyer': _party(v.buyer),
    'consignee': _party(v.consignee),
    'meta': [
      for (final f in v.meta)
        {'kind': _snake(f.kind.name), 'label': f.label, 'value': f.value},
    ],
    'void_label': v.voidLabel,
    'columns': [for (final c in v.columns) _column(c)],
    'rows': v.rows,
    'totals': [
      for (final t in v.totals)
        {
          'kind': _snake(t.kind.name),
          'label': t.label,
          'amount': _amount(t.amount),
          'text': t.text,
          'style': t.style.name,
        },
    ],
    'mrp_saving_text': v.mrpSavingText,
    'amount_in_words': v.amountInWords,
    'hsn_summary': v.hsnSummary == null
        ? null
        : {'headers': v.hsnSummary!.headers, 'rows': v.hsnSummary!.rows},
    'tax_table': v.taxTable == null
        ? null
        : {
            'columns': [for (final c in v.taxTable!.columns) _column(c)],
            'rows': v.taxTable!.rows,
            'rates': v.taxTable!.rates,
            'totals': v.taxTable!.totals,
          },
    'payment': {
      'lines': [
        for (final l in v.payment.lines)
          {'label': l.label, 'value': l.value, 'bold': l.bold},
      ],
      'bank_details': v.payment.bankDetails,
      'upi': upi == null
          ? null
          : {
              'upi_id': upi.upiId,
              'link': upi.link,
              'amount': _amount(upi.amount),
              'caption': upi.caption,
            },
    },
    'notes': v.notes,
    'terms_text': v.termsText,
    'footer_text': v.footerText,
    'copies': v.copies,
    'receipt': {
      'has_gst': r.hasGst,
      'title': r.title,
      'shop_lines': r.shopLines,
      'customer_name': r.customerName,
      'tax_mode_text': r.taxModeText,
      'void_reason': r.voidReason,
      'lines': [
        for (final l in r.lines)
          {
            'name': l.name,
            'quantity': l.quantity,
            'unit': l.unit,
            'price': _amount(l.price),
            'amount': _amount(l.amount),
            'discount': _optAmount(l.discount),
            'tax_rate': l.taxRate,
          },
      ],
      'tax_lines': [
        for (final a in r.taxLines)
          {'label': a.label, 'amount': _amount(a.amount), 'bold': a.bold},
      ],
      'discount': r.discount == null
          ? null
          : {
              'amount': _amount(r.discount!.amount),
              'amount_off': _optAmount(r.discount!.amountOff),
              'percent': _optAmount(r.discount!.percent),
            },
      'round_off': _optAmount(r.roundOff),
      'total': _amount(r.total),
      'mrp_saved': _optAmount(r.mrpSaved),
      'payment_lines': [
        for (final a in r.paymentLines)
          {'label': a.label, 'amount': _amount(a.amount), 'bold': a.bold},
      ],
      'upi': r.upi == null
          ? null
          : {
              'upi_id': r.upi!.upiId,
              'link': r.upi!.link,
              'amount': _amount(r.upi!.amount),
            },
      'item_count': r.itemCount,
      'show_shop_name': r.showShopName,
      'visible_shop_lines': r.visibleShopLines,
      'customer_lines': r.customerLines,
      'show_number': r.showNumber,
      'show_date': r.showDate,
      'show_tax_breakdown': r.showTaxBreakdown,
      'subtotal': _optAmount(r.subtotal),
      'total_discount': _optAmount(r.totalDiscount),
      'tax_added': _optAmount(r.taxAdded),
      'tax_total': _amount(r.taxTotal),
      'tax_summary': [
        for (final t in r.taxSummary)
          {
            'rate': t.rate,
            'taxable': _amount(t.taxable),
            'cgst': _amount(t.cgst),
            'sgst': _amount(t.sgst),
            'igst': _amount(t.igst),
            'cess': _amount(t.cess),
          },
      ],
    },
  };
}

String _vectors() {
  final vectors = [
    for (final c in _cases())
      () {
        // Round-trip through JSON so the view is built from exactly the rows
        // written to the file (doubles as JSON prints them).
        final input =
            jsonDecode(jsonEncode(_input(c))) as Map<String, dynamic>;
        return {
          'name': c.name,
          'covers': c.covers,
          'input': input,
          'expected': _json(_build(input)),
        };
      }(),
  ];
  return '${const JsonEncoder.withIndent('  ').convert({
    'version': 1,
    'about':
        'Stored bill/shop/bill_settings rows -> resolved InvoiceView. '
        'Generated by Storely test/invoice_view_vectors_test.dart; contract '
        'in docs/invoice_view_contract.md.',
    'vectors': vectors,
  })}\n';
}

void main() {
  test('invoice view vectors match the phone InvoiceView', () {
    final actual = _vectors();
    final file = File(_path);
    if (Platform.environment['STORELY_WRITE_INVOICE_VECTORS'] == '1') {
      file.writeAsStringSync(actual);
      return;
    }
    expect(
      file.existsSync(),
      isTrue,
      reason:
          'Run STORELY_WRITE_INVOICE_VECTORS=1 flutter test '
          'test/invoice_view_vectors_test.dart',
    );
    expect(
      actual,
      file.readAsStringSync(),
      reason:
          'InvoiceView changed: regenerate with '
          'STORELY_WRITE_INVOICE_VECTORS=1, review the diff and copy it to '
          'storelyapi tests/fixtures/invoice_view_vectors.json.',
    );
  });
}
