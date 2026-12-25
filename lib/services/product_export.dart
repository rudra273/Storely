import 'dart:io';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:excel/excel.dart' as xl;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../db/database_helper.dart';
import '../models/product.dart';

enum ExportFormat { csv, xlsx }

/// Product list export. Columns match the importer's standard headers, so
/// an exported file can be edited and imported back.
class ProductExport {
  static const headers = [
    'product_name',
    'product_code',
    'barcode',
    'category',
    'unit',
    'item_type',
    'tax_type',
    'hsn_code',
    'gst_percent',
    'cess_percent',
    'purchase_price',
    'selling_price',
    'mrp_price',
    'quantity',
    'reorder_level',
  ];

  static String _safeText(Object? value) {
    final text = '${value ?? ''}';
    if (text.isNotEmpty &&
        const {'=', '+', '-', '@', '\t', '\r'}.contains(text[0])) {
      return "'$text";
    }
    return text;
  }

  static List<List<Object?>> rows(List<Product> products) => [
    headers,
    for (final p in products)
      [
        p.name,
        p.productCode ?? '',
        p.barcode ?? '',
        p.category ?? '',
        p.unit ?? '',
        p.itemType,
        p.taxType,
        p.hsnCode ?? '',
        p.gstPercent ?? '',
        p.cessPercent == 0 ? '' : _num(p.cessPercent),
        // Blank for whoever may not see costs.
        DatabaseHelper.instance.seesCost ? _num(p.purchasePrice) : '',
        _num(p.sellingPrice),
        p.printedMrp == null ? '' : _num(p.printedMrp!),
        p.trackStock ? _num(p.quantity) : '',
        p.reorderLevel == null ? '' : _num(p.reorderLevel!),
      ],
  ];

  static String toCsv(List<Product> products) =>
      '\uFEFF${const ListToCsvConverter().convert([
        for (final row in rows(products)) [for (final cell in row) cell is num ? cell : _safeText(cell)],
      ])}';

  static Uint8List toXlsx(List<Product> products) {
    final book = xl.Excel.createExcel();
    final sheetName = book.getDefaultSheet() ?? 'Sheet1';
    book.rename(sheetName, 'Products');
    final sheet = book['Products'];
    for (final row in rows(products)) {
      sheet.appendRow([
        for (final cell in row)
          cell is num
              ? xl.DoubleCellValue(cell.toDouble())
              : xl.TextCellValue(_safeText(cell)),
      ]);
    }
    return Uint8List.fromList(book.encode()!);
  }

  /// Writes the export to a temp file and opens the share sheet.
  static Future<void> share(
    List<Product> products, {
    required ExportFormat format,
    String shopName = 'Storely',
  }) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final ext = format == ExportFormat.csv ? 'csv' : 'xlsx';
    final file = File('${dir.path}/products_$stamp.$ext');
    if (format == ExportFormat.csv) {
      await file.writeAsString(toCsv(products));
    } else {
      await file.writeAsBytes(toXlsx(products));
    }
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: '$shopName products ($stamp)',
      ),
    );
  }

  static num _num(double v) =>
      v == v.roundToDouble() ? v.toInt() : double.parse(v.toStringAsFixed(4));
}
