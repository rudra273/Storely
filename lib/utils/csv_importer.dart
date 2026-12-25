import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:archive/archive.dart';
import 'package:csv/csv.dart';
import 'package:crypto/crypto.dart';
import 'package:excel/excel.dart' as xl;
import 'package:flutter/foundation.dart';
import 'package:xml/xml.dart';
import '../models/product.dart';

/// One file row that could not be imported.
class ImportRowError {
  final int row;
  final String message;

  const ImportRowError(this.row, this.message);

  @override
  String toString() => 'Row $row: $message';
}

class ImportProductRow {
  final int number;
  final Product product;

  /// False when the file gives no selling price and the cost stands in for it.
  final bool priced;
  const ImportProductRow(this.number, this.product, {this.priced = true});
}

/// Parsed rows ready to import plus the rows that were skipped.
class ImportParseResult {
  final List<Product> products;
  final List<ImportRowError> errors;
  final List<ImportProductRow> rows;
  final List<String> warnings;

  /// SHA-256 of the file, the same on the phone and the website.
  final String? fileKey;

  const ImportParseResult(
    this.products,
    this.errors, {
    this.rows = const [],
    this.warnings = const [],
    this.fileKey,
  });

  /// Without the rows at [left], which are positions in [products].
  ImportParseResult without(Set<int> left) => ImportParseResult(
    [
      for (final (i, product) in products.indexed)
        if (!left.contains(i)) product,
    ],
    errors,
    rows: [
      for (final (i, row) in rows.indexed)
        if (!left.contains(i)) row,
    ],
    warnings: warnings,
    fileKey: fileKey,
  );
}

/// Which column of a file holds what. [header] is the row with the headings,
/// or null when the file starts with its first item.
class ColumnChoice {
  final int? header;
  final Map<String, int> columns;
  const ColumnChoice(this.header, this.columns);
}

/// The cells of a file, before anyone says what its columns hold.
class ImportFile {
  final List<List<dynamic>> rows;

  /// A supplier's bill. False: a list of the shop's own items.
  final bool purchase;
  final String fileKey;
  const ImportFile(this.rows, {required this.purchase, required this.fileKey});

  int get width => rows.fold(0, (most, row) => math.max(most, row.length));

  String cell(int row, int column) =>
      column < rows[row].length ? rows[row][column].toString().trim() : '';

  bool isBlank(int row) => CsvImporter._isBlankRow(rows[row]);
}

class CsvImporter {
  static const requiredColumns = ['product_name', 'quantity', 'purchase_price'];
  static const optionalColumns = [
    'product_code',
    'barcode',
    'category',
    'selling_price',
    'unit',
    'hsn_code',
    'gst_percent',
    'reorder_level',
    'mrp_price',
    'batch_no',
    'expiry_date',
  ];

  /// Other header spellings shop files use for each column (after
  /// normalising: lower case, words joined by "_").
  static const _aliases = <String, List<String>>{
    'product_name': [
      'name',
      'product',
      'item',
      'item_name',
      'description',
      'नाम',
      'आइटम',
      'सामान',
      'माल',
      'वस्तु',
      'विवरण',
      'आइटम_का_नाम',
      'सामान_का_नाम',
      'माल_का_नाम',
      'वस्तु_का_नाम',
    ],
    'quantity': [
      'qty',
      'stock',
      'opening_stock',
      'quantity_in_stock',
      'मात्रा',
      'स्टॉक',
      'नग',
    ],
    'purchase_price': [
      'cost',
      'cost_price',
      'buy_price',
      'buying_price',
      'purchase_rate',
      'खरीद_मूल्य',
      'खरीद_भाव',
      'खरीद_दर',
      'खरीद_रेट',
      'खरीद_कीमत',
      'लागत',
    ],
    'selling_price': [
      'price',
      'sale_price',
      'sales_price',
      'rate',
      'sale_rate',
      'बिक्री_मूल्य',
      'बिक्री_भाव',
      'बिक्री_दर',
      'बिक्री_रेट',
      'बिक्री_कीमत',
      ..._hindiRates,
      'mrp',
      'एमआरपी',
    ],
    'product_code': ['code', 'item_code', 'sku', 'कोड', 'आइटम_कोड'],
    'barcode': ['bar_code', 'ean', 'upc', 'बारकोड'],
    'category': ['group', 'item_group', 'श्रेणी'],
    'unit': ['uom', 'units', 'इकाई', 'यूनिट'],
    'hsn_code': ['hsn', 'hsn_sac', 'sac', 'hsn_sac_code', 'एचएसएन'],
    'gst_percent': [
      'gst',
      'gst_rate',
      'tax',
      'tax_rate',
      'gst_percentage',
      'जीएसटी',
    ],
    'reorder_level': ['reorder', 'min_stock', 'minimum_stock', 'low_stock'],
    'batch_no': ['batch', 'lot_no', 'बैच'],
    'expiry_date': ['expiry', 'expires', 'एक्सपायरी'],
    // Only when the file also has a selling price column; a lone "MRP"
    // column is taken as the selling price (above).
    'mrp_price': ['mrp', 'printed_mrp', 'max_retail_price', 'एमआरपी'],
  };

  /// On a supplier's bill a plain "Rate" or "Price" is what the shop pays,
  /// unless the file has a clearer cost column.
  static const _rateAliases = [
    'rate',
    'price',
    'unit_price',
    'unit_rate',
    'basic_rate',
    ..._hindiRates,
  ];

  /// "मूल्य" is left out: on a bill it is often the amount of the line.
  static const _hindiRates = ['भाव', 'दर', 'रेट', 'कीमत'];

  /// Headings are looked for in this many rows, below any shop name or bill
  /// number.
  static const _headerSearchRows = 20;

  static String _columnGuide({required bool purchase}) => purchase
      ? 'Required columns: ${requiredColumns.join(', ')}\n'
            'Optional columns: ${optionalColumns.join(', ')}'
      : 'Required columns: product_name, and selling_price or purchase_price\n'
            'Optional columns: quantity, ${optionalColumns.where((c) => c != 'selling_price').join(', ')}';

  /// What [columns] still lacks. A supplier's bill needs a quantity and a cost.
  /// An item list needs one price; it may have no stock and no cost.
  static List<String> missingColumns(
    Map<String, int?> columns, {
    required bool purchase,
  }) => [
    if (purchase)
      for (final column in requiredColumns)
        if (columns[column] == null) column,
    if (!purchase) ...[
      if (columns['product_name'] == null) 'product_name',
      if (columns['selling_price'] == null && columns['purchase_price'] == null)
        'selling_price',
    ],
  ];

  /// Parses a CSV or Excel file and returns a list of Products.
  static Future<List<Product>> parseFile(
    String filePath, {
    String? fileName,
    String? extension,
  }) async {
    final ext = extension ?? (fileName ?? filePath).split('.').last;
    final bytes = await File(filePath).readAsBytes();

    return parseBytes(bytes, fileName: fileName ?? filePath, extension: ext);
  }

  /// Parses CSV or Excel bytes from file pickers that do not expose a path.
  /// Throws if any row has an error; see [parseBytesDetailed] to import the
  /// valid rows and list the rest.
  static Future<List<Product>> parseBytes(
    Uint8List bytes, {
    required String fileName,
    String? extension,
  }) async {
    final result = await parseBytesDetailed(
      bytes,
      fileName: fileName,
      extension: extension,
    );
    if (result.errors.isNotEmpty) {
      final preview = result.errors.take(10).join('\n');
      final suffix = result.errors.length > 10
          ? '\n...and ${result.errors.length - 10} more row errors'
          : '';
      throw Exception('Import failed:\n$preview$suffix');
    }
    return result.products;
  }

  /// Like [parseBytes], but returns the valid rows with per-row errors
  /// instead of failing the whole file. File-level problems still throw.
  /// In an [itemList] a plain "Rate" is the selling price, not the cost.
  static Future<ImportParseResult> parseBytesDetailed(
    Uint8List bytes, {
    required String fileName,
    String? extension,
    bool itemList = false,
  }) async {
    final file = await readFile(
      bytes,
      fileName: fileName,
      extension: extension,
      itemList: itemList,
    );
    final rows = file.rows;
    if (rows.isEmpty) throw Exception('File is empty');
    if (rows.length < 2) {
      throw Exception('File must have a header row and at least one data row');
    }
    final header = _readHeader(rows, purchase: file.purchase);
    final missing = missingColumns(header.mapping, purchase: file.purchase);
    if (missing.isNotEmpty) {
      throw Exception(
        'Missing required column(s): ${missing.join(', ')}\n'
        '${_columnGuide(purchase: file.purchase)}\n'
        'Found headers: ${header.row.join(", ")}',
      );
    }
    return parseColumns(file, header.choice);
  }

  /// The columns our own heading rules find, or null when they do not find
  /// every one that is needed.
  static ColumnChoice? findColumns(ImportFile file) {
    if (file.rows.length < 2 || file.rows.every(_isBlankRow)) return null;
    final header = _readHeader(file.rows, purchase: file.purchase);
    return missingColumns(header.mapping, purchase: file.purchase).isEmpty
        ? header.choice
        : null;
  }

  /// The cells of a CSV or Excel file.
  static Future<ImportFile> readFile(
    Uint8List bytes, {
    required String fileName,
    String? extension,
    bool itemList = false,
  }) async {
    final ext = (extension ?? fileName.split('.').last).toLowerCase();

    if (bytes.isEmpty) throw Exception('File is empty or could not be read');
    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('Choose a file smaller than 5 MB.');
    }

    List<List<dynamic>> rows;

    if (ext == 'xlsx') {
      rows = await _readExcel(bytes);
    } else if (ext == 'xls') {
      throw Exception(
        'Old .xls files are not supported. Save it as .xlsx or CSV and try again.',
      );
    } else {
      final content = utf8
          .decode(bytes, allowMalformed: true)
          .replaceFirst('\uFEFF', '');
      rows = _readCsv(content, purchase: !itemList);
    }

    return ImportFile(
      rows,
      purchase: !itemList,
      fileKey: sha256.convert(bytes).toString(),
    );
  }

  /// Every row of [file], with its columns as [choice] says.
  static ImportParseResult parseColumns(ImportFile file, ColumnChoice choice) {
    final rows = file.rows;
    final purchase = file.purchase;
    final mapping = choice.columns;
    final headings = choice.header == null
        ? const <dynamic>[]
        : rows[choice.header!];
    final recognized = mapping.values.toSet();
    final ignored = [
      for (final (i, heading) in headings.indexed)
        if (!recognized.contains(i) && heading.toString().trim().isNotEmpty)
          heading.toString().trim(),
    ];
    final warnings = ignored.isEmpty
        ? <String>[]
        : ['Ignored columns: ${ignored.join(', ')}'];

    final products = <Product>[];
    final errors = <ImportRowError>[];
    final numbered = <ImportProductRow>[];
    var unpriced = 0, uncosted = 0;
    for (int i = (choice.header ?? -1) + 1; i < rows.length; i++) {
      final row = rows[i];
      if (_isBlankRow(row)) continue;

      final rowNumber = i + 1;
      final rowErrors = <String>[];
      final name = _getString(row, mapping['product_name']);
      if (name == null || name.isEmpty) {
        errors.add(ImportRowError(rowNumber, 'Product name is required'));
        continue;
      }
      if (_total.hasMatch(name)) {
        errors.add(
          ImportRowError(rowNumber, '"$name" looks like a total, not an item'),
        );
        continue;
      }

      final sellingPrice = _getMoney(
        row,
        mapping['selling_price'],
        'Selling price',
        rowNumber,
        rowErrors,
      );
      final purchasePrice = (purchase ? _getRequiredMoney : _getMoney)(
        row,
        mapping['purchase_price'],
        'Purchase price',
        rowNumber,
        rowErrors,
      );
      final quantity = (purchase ? _getRequiredQuantity : _getQuantity)(
        row,
        mapping['quantity'],
        rowNumber,
        rowErrors,
      );
      final gstPercent = _getMoney(
        row,
        mapping['gst_percent'],
        'GST %',
        rowNumber,
        rowErrors,
      );
      if (gstPercent != null && !gstRates.contains(gstPercent)) {
        rowErrors.add(
          'Row $rowNumber: GST % must be one of '
          '${gstRates.map(_trimNumber).join(', ')}',
        );
      }
      final reorderLevel = _getQuantity(
        row,
        mapping['reorder_level'],
        rowNumber,
        rowErrors,
      );
      final printedMrp = _getMoney(
        row,
        mapping['mrp_price'],
        'MRP',
        rowNumber,
        rowErrors,
      );
      final hsn = _getString(row, mapping['hsn_code']);
      final expiryText = _getString(row, mapping['expiry_date']);
      DateTime? expiry;
      if (expiryText != null) {
        expiry = parseDay(expiryText);
        if (expiry == null) {
          rowErrors.add(
            'Row $rowNumber: Expiry must be a valid YYYY-MM-DD or DD/MM/YYYY date',
          );
        }
      }
      final batch = _getString(row, mapping['batch_no']);
      if (batch != null && batch.length > 100) {
        rowErrors.add('Row $rowNumber: Batch is too long');
      }
      if (hsn != null && !RegExp(r'^\d{4,8}$').hasMatch(hsn)) {
        rowErrors.add('Row $rowNumber: HSN/SAC code must be 4 to 8 digits');
      }

      // A price of 0 on a list says no more than an empty cell.
      final priced = purchase ? sellingPrice != null : (sellingPrice ?? 0) > 0;
      final costed = (purchasePrice ?? 0) > 0;
      if (!purchase && !priced && !costed && rowErrors.isEmpty) {
        rowErrors.add('Row $rowNumber: Selling price is required');
      }

      if (rowErrors.isNotEmpty) {
        errors.add(
          ImportRowError(
            rowNumber,
            rowErrors
                .map((e) => e.replaceFirst('Row $rowNumber: ', ''))
                .join('; '),
          ),
        );
        continue;
      }

      final product = Product(
        productCode: _getString(row, mapping['product_code']),
        barcode: _getString(row, mapping['barcode']),
        name: name,
        category: _getString(row, mapping['category']),
        hsnCode: hsn,
        gstPercent: gstPercent,
        // Without a selling price column the item sells at cost until edited.
        sellingPrice: priced ? sellingPrice! : purchasePrice ?? 0,
        purchasePrice: purchasePrice ?? 0,
        quantity: quantity ?? 0,
        reorderLevel: reorderLevel,
        printedMrp: (printedMrp ?? 0) > 0 ? printedMrp : null,
        unit:
            _getString(row, mapping['unit']) ??
            quantityUnit(_getString(row, mapping['quantity'])),
        source: ProductSource.imported,
        purchaseBatchNo: batch,
        purchaseExpiry: expiry,
      );
      if (!priced) unpriced++;
      if (!costed) uncosted++;
      products.add(product);
      numbered.add(ImportProductRow(rowNumber, product, priced: priced));
    }

    if (unpriced > 0) {
      warnings.add(
        '$unpriced ${unpriced == 1 ? 'row has' : 'rows have'} no selling '
        'price. A new item from ${unpriced == 1 ? 'it' : 'them'} will sell at '
        'cost until you change its price.',
      );
    }
    if (!purchase && uncosted > 0) {
      warnings.add(
        '$uncosted ${uncosted == 1 ? 'row has' : 'rows have'} no purchase '
        'price. Items you already have keep theirs. A new item has none until '
        'you add it, so its profit will look too high.',
      );
    }
    return ImportParseResult(
      products,
      errors,
      rows: numbered,
      warnings: warnings,
      fileKey: file.fileKey,
    );
  }

  static final _total = RegExp(
    r'^((grand|sub)[\s-]*)?total$|^(कुल|योग|कुल योग)$',
    caseSensitive: false,
  );

  static const gstRates = [0.0, 0.25, 3.0, 5.0, 12.0, 18.0, 28.0, 40.0];

  static String _trimNumber(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  /// The first row naming every required column, so lines above the table are
  /// skipped. Otherwise the first row with any text, to report what is missing.
  static _HeaderMatch _readHeader(
    List<List<dynamic>> rows, {
    required bool purchase,
  }) {
    _HeaderMatch? first;
    for (var i = 0; i < rows.length; i++) {
      if (_isBlankRow(rows[i])) continue;
      if (first != null && i >= _headerSearchRows) break;
      final match = _HeaderMatch(
        index: i,
        row: rows[i],
        mapping: _mapColumns(
          rows[i].map((v) => _normaliseHeader(v)).toList(),
          purchase: purchase,
        ),
      );
      if (missingColumns(match.mapping, purchase: purchase).isEmpty) {
        return match;
      }
      first ??= match;
    }
    return first ?? (throw Exception('File is empty'));
  }

  /// Reads CSV content into rows.
  static List<List<dynamic>> _readCsv(
    String content, {
    required bool purchase,
  }) {
    // Keep every cell as text: number parsing turned barcodes/codes like
    // "001234" into 1234 and long codes into doubles, so they never matched.
    final lines = content.split('\n');
    final top = lines.take(_headerSearchRows).join('\n');
    List<List<dynamic>> read(String text, String separator) =>
        CsvToListConverter(
          shouldParseNumbers: false,
          fieldDelimiter: separator,
        ).convert(text, eol: '\n');
    const separators = [',', ';', '\t'];
    for (final separator in separators) {
      final found = read(top, separator).any(
        (row) => missingColumns(
          _mapColumns(
            row.map((v) => _normaliseHeader(v as Object)).toList(),
            purchase: purchase,
          ),
          purchase: purchase,
        ).isEmpty,
      );
      if (found) return read(content, separator);
    }
    // The one that splits the most lines, then the one with the most cells.
    int count(String separator) {
      final cells = read(top, separator).map((row) => row.length);
      return cells.where((n) => n > 1).length * 1000 +
          cells.fold(0, (sum, n) => sum + n);
    }

    return read(
      content,
      separators.reduce((best, s) => count(s) > count(best) ? s : best),
    );
  }

  /// Reads an Excel file on a background isolate to prevent UI jank/crashes.
  static Future<List<List<dynamic>>> _readExcel(Uint8List bytes) async {
    // Run the heavy Excel decoding on a background isolate
    return compute(_decodeExcelBytes, bytes);
  }

  /// Top-level function for compute() — decodes Excel bytes into rows of strings.
  static List<List<dynamic>> _decodeExcelBytes(Uint8List bytes) {
    try {
      return _decodeExcelWithPackage(bytes);
    } catch (packageError) {
      try {
        return _decodeXlsxArchive(bytes);
      } catch (fallbackError) {
        throw Exception(
          'Failed to decode Excel file. Package decoder error: $packageError. Fallback decoder error: $fallbackError',
        );
      }
    }
  }

  static List<List<dynamic>> _decodeExcelWithPackage(Uint8List bytes) {
    xl.Excel excel;
    try {
      excel = xl.Excel.decodeBytes(bytes);
    } catch (e) {
      throw Exception('Failed to decode Excel file: $e');
    }

    if (excel.tables.isEmpty) {
      throw Exception('No sheets found in the Excel file');
    }

    // Try to find the first non-empty sheet
    xl.Sheet? sheet;
    String? foundSheetName;

    for (final name in excel.tables.keys) {
      final s = excel.tables[name];
      if (s != null &&
          s.rows.any(
            (row) => row.any((cell) => _cellToString(cell).trim().isNotEmpty),
          )) {
        sheet = s;
        foundSheetName = name;
        break;
      }
    }

    if (sheet == null || foundSheetName == null) {
      throw Exception('All sheets in the Excel file are empty');
    }

    // The package reads a formula's text, not its result. Excel saves the last
    // result beside it, so take that from the file itself.
    List<List<dynamic>>? results;
    if (sheet.rows.any(
      (row) => row.any((cell) => cell?.value is xl.FormulaCellValue),
    )) {
      try {
        results = _decodeXlsxArchive(bytes);
      } catch (_) {
        results = const []; // The cells are then reported as missing.
      }
    }

    final rows = <List<dynamic>>[];
    for (final (r, row) in sheet.rows.indexed) {
      final values = <String>[];
      for (final (c, cell) in row.indexed) {
        if (cell?.value is xl.FormulaCellValue) {
          final saved = results!;
          values.add(
            r < saved.length && c < saved[r].length
                ? saved[r][c].toString()
                : '',
          );
        } else {
          values.add(_cellToString(cell));
        }
      }
      rows.add(values);
    }

    return rows;
  }

  /// Fallback XLSX reader for workbooks that crash package:excel while decoding.
  ///
  /// XLSX files are zip archives containing worksheet XML. This reader extracts
  /// raw cell text from the first non-empty sheet, which is enough for imports.
  static List<List<dynamic>> _decodeXlsxArchive(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final sharedStrings = _readSharedStrings(archive);
    final sheetPaths = _readSheetPaths(archive);

    if (sheetPaths.isEmpty) {
      throw Exception('No worksheet XML found in the Excel file');
    }

    for (final path in sheetPaths) {
      final sheetXml = _archiveText(archive, path);
      if (sheetXml == null) continue;

      final rows = _readSheetRows(sheetXml, sharedStrings);
      if (rows.any((row) => !_isBlankRow(row))) return rows;
    }

    throw Exception('All sheets in the Excel file are empty');
  }

  static List<String> _readSharedStrings(Archive archive) {
    final xml = _archiveText(archive, 'xl/sharedStrings.xml');
    if (xml == null) return const [];

    final document = XmlDocument.parse(xml);
    return document.findAllElements('si').map((node) {
      return node
          .findAllElements('t')
          .where((textNode) => textNode.parentElement?.name.local != 'rPh')
          .map((textNode) => textNode.innerText)
          .join();
    }).toList();
  }

  static List<String> _readSheetPaths(Archive archive) {
    final workbookXml = _archiveText(archive, 'xl/workbook.xml');
    if (workbookXml == null) return _fallbackSheetPaths(archive);

    final relationships = _readWorkbookRelationships(archive);
    final document = XmlDocument.parse(workbookXml);
    final paths = <String>[];

    for (final sheet in document.findAllElements('sheet')) {
      final relationshipId = sheet.getAttribute('r:id');
      final target = relationshipId == null
          ? null
          : relationships[relationshipId];
      if (target != null) {
        paths.add(_normaliseXlsxPath(target));
        continue;
      }

      final sheetId = sheet.getAttribute('sheetId');
      if (sheetId != null) paths.add('xl/worksheets/sheet$sheetId.xml');
    }

    return paths.isEmpty ? _fallbackSheetPaths(archive) : paths;
  }

  static Map<String, String> _readWorkbookRelationships(Archive archive) {
    final xml = _archiveText(archive, 'xl/_rels/workbook.xml.rels');
    if (xml == null) return const {};

    final document = XmlDocument.parse(xml);
    final relationships = <String, String>{};

    for (final relationship in document.findAllElements('Relationship')) {
      final id = relationship.getAttribute('Id');
      final target = relationship.getAttribute('Target');
      if (id != null && target != null) relationships[id] = target;
    }

    return relationships;
  }

  static List<String> _fallbackSheetPaths(Archive archive) {
    final paths = archive.files
        .where(
          (file) =>
              file.isFile &&
              file.name.startsWith('xl/worksheets/') &&
              file.name.endsWith('.xml'),
        )
        .map((file) => file.name)
        .toList();

    paths.sort();
    return paths;
  }

  static List<List<dynamic>> _readSheetRows(
    String sheetXml,
    List<String> sharedStrings,
  ) {
    final document = XmlDocument.parse(sheetXml);
    final rows = <List<dynamic>>[];

    for (final row in document.findAllElements('row')) {
      final values = <String>[];

      for (final cell in row.findElements('c')) {
        final columnIndex = _cellColumnIndex(cell.getAttribute('r'));
        final index = columnIndex ?? values.length;
        while (values.length <= index) {
          values.add('');
        }
        values[index] = _readCellValue(cell, sharedStrings);
      }

      final rowNumber =
          int.tryParse(row.getAttribute('r') ?? '') ?? (rows.length + 1);
      if (rowNumber > 2020) throw Exception('Worksheet has too many rows.');
      while (rows.length < rowNumber - 1) {
        rows.add(<String>[]);
      }
      rows.add(values);
    }

    return rows;
  }

  static String _readCellValue(XmlElement cell, List<String> sharedStrings) {
    final type = cell.getAttribute('t');

    if (type == 'inlineStr') {
      return cell.findAllElements('t').map((node) => node.innerText).join();
    }

    final value = _firstChildText(cell, 'v');
    if (value == null) return '';

    if (type == 's') {
      final index = int.tryParse(value);
      if (index == null || index < 0 || index >= sharedStrings.length) {
        return '';
      }
      return sharedStrings[index];
    }

    if (type == 'b') return value == '1' ? 'true' : 'false';

    return value;
  }

  static String? _firstChildText(XmlElement element, String name) {
    for (final child in element.findElements(name)) {
      return child.innerText;
    }
    return null;
  }

  static int? _cellColumnIndex(String? cellReference) {
    if (cellReference == null || cellReference.isEmpty) return null;

    var index = 0;
    var foundLetter = false;
    for (final unit in cellReference.codeUnits) {
      final upper = unit >= 97 && unit <= 122 ? unit - 32 : unit;
      if (upper < 65 || upper > 90) break;
      foundLetter = true;
      index = index * 26 + (upper - 64);
    }

    return foundLetter ? index - 1 : null;
  }

  static String _normaliseXlsxPath(String target) {
    var path = target.replaceAll('\\', '/');
    if (path.startsWith('/')) path = path.substring(1);
    if (!path.startsWith('xl/')) path = 'xl/$path';

    final parts = <String>[];
    for (final part in path.split('/')) {
      if (part.isEmpty || part == '.') continue;
      if (part == '..') {
        if (parts.isNotEmpty) parts.removeLast();
      } else {
        parts.add(part);
      }
    }

    return parts.join('/');
  }

  static String? _archiveText(Archive archive, String path) {
    final file = archive.findFile(path);
    if (file == null || !file.isFile) return null;

    file.decompress();
    return utf8.decode(file.content as List<int>, allowMalformed: true);
  }

  /// Safely extracts a string from an Excel Data cell.
  static String _cellToString(xl.Data? cell) {
    if (cell == null) return '';
    try {
      final v = cell.value;
      if (v == null) return '';

      // Excel v4 uses CellValue sealed class
      // We use .toString() on the inner value to be safe
      if (v is xl.DateCellValue) {
        return v.asDateTimeUtc().toIso8601String().substring(0, 10);
      }
      if (v is xl.DateTimeCellValue) {
        return v.asDateTimeUtc().toIso8601String().substring(0, 10);
      }
      if (v is xl.TextCellValue) return v.value.toString();
      if (v is xl.IntCellValue) return v.value.toString();
      if (v is xl.DoubleCellValue) return v.value.toString();
      if (v is xl.BoolCellValue) return v.value.toString();
      if (v is xl.FormulaCellValue) return v.formula;

      // Handle Date/Time types if they exist in this version
      return v.toString();
    } catch (e) {
      return ''; // Silently skip problematic cells
    }
  }

  /// Maps standard header names (and their [_aliases]) to field names.
  /// An exact standard name wins over an alias.
  static Map<String, int?> _mapColumns(
    List<String> headers, {
    required bool purchase,
  }) {
    final mapping = <String, int?>{
      for (final column in [...requiredColumns, ...optionalColumns])
        column: null,
    };
    for (int i = 0; i < headers.length; i++) {
      if (mapping.containsKey(headers[i]) && mapping[headers[i]] == null) {
        mapping[headers[i]] = i;
      }
    }
    void find(String column, List<String> names) {
      if (mapping[column] != null) return;
      for (int i = 0; i < headers.length; i++) {
        if (names.contains(headers[i]) && !mapping.values.contains(i)) {
          mapping[column] = i;
          return;
        }
      }
    }

    for (final entry in _aliases.entries) {
      find(entry.key, entry.value);
      if (purchase && entry.key == 'purchase_price') {
        find(entry.key, _rateAliases);
      }
    }
    return mapping;
  }

  /// "Product Name", "product-name" and " PRODUCT_NAME " all become
  /// "product_name"; "GST %" becomes "gst". Hindi is compared without the dot
  /// under a letter, which is often left out.
  static String _normaliseHeader(Object value) => value
      .toString()
      .trim()
      .toLowerCase()
      .replaceAll(RegExp(r'\(.*?\)'), '')
      .replaceAll(RegExp('[\u093c\u200c\u200d]'), '')
      .replaceAllMapped(
        RegExp('[\u0958-\u095f]'),
        (m) => 'कखगजडढफय'[m[0]!.codeUnitAt(0) - 0x0958],
      )
      .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');

  static String? _getString(List row, int? index) {
    if (index == null || index >= row.length) return null;
    final val = row[index].toString().trim();
    return val.isEmpty ? null : val;
  }

  static bool _isBlankRow(List row) {
    return row.every((value) => value.toString().trim().isEmpty);
  }

  static double? _getMoney(
    List row,
    int? index,
    String label,
    int rowNumber,
    List<String> errors,
  ) {
    final value = _getDouble(row, index, label, rowNumber, errors);
    if (value != null && value < 0) {
      errors.add('Row $rowNumber: $label cannot be negative');
    }
    return value;
  }

  static double? _getRequiredMoney(
    List row,
    int? index,
    String label,
    int rowNumber,
    List<String> errors,
  ) {
    final value = _getMoney(row, index, label, rowNumber, errors);
    if (value == null && !_hasCellValue(row, index)) {
      errors.add('Row $rowNumber: $label is required');
    }
    return value;
  }

  static double? _getQuantity(
    List row,
    int? index,
    int rowNumber,
    List<String> errors,
  ) {
    final value = _getDouble(row, index, 'Quantity', rowNumber, errors);
    if (value != null && value < 0) {
      errors.add('Row $rowNumber: Quantity cannot be negative');
    }
    return value;
  }

  static double? _getRequiredQuantity(
    List row,
    int? index,
    int rowNumber,
    List<String> errors,
  ) {
    final value = _getQuantity(row, index, rowNumber, errors);
    if (value == null && !_hasCellValue(row, index)) {
      errors.add('Row $rowNumber: Quantity is required');
    }
    return value;
  }

  static double? _getDouble(
    List row,
    int? index,
    String label,
    int rowNumber,
    List<String> errors,
  ) {
    if (index == null || index >= row.length) return null;
    final raw = row[index].toString().trim();
    if (raw.isEmpty) return null;
    final value = parseIndianNumber(
      label == 'GST %' ? raw.replaceFirst(RegExp(r'\s*%$'), '') : raw,
    );
    if (value == null) {
      errors.add('Row $rowNumber: Invalid $label "$raw"');
    }
    return value;
  }

  /// Parses amounts as Indian shops write them: "Rs.250", "₹ 1,25,000.50",
  /// "INR 99", "250/-", and quantities with a unit ("2.5 kg"). Returns null for anything else instead of guessing
  /// (the old digit-stripping read "Rs.250" as 0.25).
  @visibleForTesting
  static double? parseIndianNumber(String raw) {
    var text = raw.trim().toLowerCase().replaceAllMapped(
      RegExp('[०-९]'),
      (m) => '${m[0]!.codeUnitAt(0) - 0x0966}',
    );
    text = text.replaceFirst(RegExp(r'^(rs\.?|inr|₹|रु\.?)\s*'), '');
    text = text.replaceFirst(RegExp(r'\s*/-$'), '');
    text = text.replaceAll(',', '');
    // Optional trailing unit word, e.g. "2.5 kg", "10 pcs", "250 rs".
    final match = RegExp(
      r'^(-?\d+(\.\d+)?)\s*[a-z\u0900-\u0963]*\.?$',
    ).firstMatch(text);
    return match == null ? null : double.tryParse(match.group(1)!);
  }

  /// The unit written after a quantity: "Pcs" in "40 Pcs". Tally has no column
  /// for it.
  @visibleForTesting
  static String? quantityUnit(String? raw) {
    final unit = RegExp(
      r'[0-9०-९]\s*([A-Za-z\u0900-\u0963]+)\.?$',
    ).firstMatch(raw ?? '')?.group(1);
    return const {'rs', 'inr', 'रु'}.contains(unit?.toLowerCase())
        ? null
        : unit;
  }

  /// 2026-12-24, or day first as India writes it: 24/12/2026, 24-12-26. A month
  /// and year alone, such as 12/27, is the last day of that month. Null for
  /// anything else.
  @visibleForTesting
  static DateTime? parseDay(String raw) {
    DateTime? day(int year, int month, int day) {
      final date = DateTime(year, month, day);
      return date.month == month && date.day == day ? date : null;
    }

    int year(String text) => int.parse(text) + (text.length == 2 ? 2000 : 0);
    final text = raw.trim();
    if (RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text) case final m?) {
      return day(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
    }
    if (RegExp(r'^(\d{1,2})([/.-])(\d{1,2})\2(\d{4}|\d{2})$').firstMatch(text)
        case final m?) {
      return day(year(m[4]!), int.parse(m[3]!), int.parse(m[1]!));
    }
    if (RegExp(r'^(\d{1,2})[/.-](\d{4}|\d{2})$').firstMatch(text)
        case final m?) {
      final month = int.parse(m[1]!), of = year(m[2]!);
      // "05/11" is more likely a day and a month than the year 2011.
      if (month < 1 || month > 12 || of < 2020) return null;
      return DateTime(of, month + 1, 0);
    }
    return null;
  }

  static bool _hasCellValue(List row, int? index) {
    if (index == null || index >= row.length) return false;
    return row[index].toString().trim().isNotEmpty;
  }
}

class _HeaderMatch {
  final int index;
  final List<dynamic> row;
  final Map<String, int?> mapping;

  const _HeaderMatch({
    required this.index,
    required this.row,
    required this.mapping,
  });

  ColumnChoice get choice => ColumnChoice(index, {
    for (final MapEntry(:key, :value) in mapping.entries) key: ?value,
  });
}
