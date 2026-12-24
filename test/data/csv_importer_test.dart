import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:excel/excel.dart' as xl;
import 'package:flutter_test/flutter_test.dart';
import 'package:storely/models/product.dart';
import 'package:storely/utils/csv_importer.dart';

void main() {
  Future<ImportParseResult> csv(String text) => CsvImporter.parseBytesDetailed(
    Uint8List.fromList(utf8.encode(text)),
    fileName: 'bill.csv',
  );

  test('lines above the headings are skipped, with any separator', () async {
    for (final separator in [',', ';', '\t']) {
      final table = 'Item,Qty,Cost\nSoap,5,20\n'.replaceAll(',', separator);
      final result = await csv('Shree Traders, Pune\nBill no 41\n\n$table');
      expect(result.errors, isEmpty);
      expect(result.rows.single.number, 5);
      expect(result.products.single.name, 'Soap');
      expect(result.products.single.purchasePrice, 20);
    }
  });

  test('a plain Rate on a bill is the cost, unless a cost is given', () async {
    final bill = await csv('Item,Qty,Rate,MRP\nSoap,5,20,30\n');
    expect(bill.products.single.purchasePrice, 20);
    expect(bill.products.single.sellingPrice, 30);
    expect(bill.warnings, isEmpty);
    final both = await csv('Item,Qty,Rate,Cost\nSoap,5,30,20\n');
    expect(both.products.single.purchasePrice, 20);
    expect(both.products.single.sellingPrice, 30);
  });

  test('a missing selling price is pointed out', () async {
    final result = await csv('Item,Qty,Rate\nSoap,5,20\n');
    expect(result.products.single.sellingPrice, 20);
    expect(result.warnings.single, contains('no selling price'));
  });

  Future<ImportParseResult> list(String text) => CsvImporter.parseBytesDetailed(
    Uint8List.fromList(utf8.encode(text)),
    fileName: 'items.csv',
    itemList: true,
  );

  test(
    'an item list needs a name and one price, a purchase needs more',
    () async {
      final prices = await list('Item,Rate,MRP\nSoap,30,35\nTea,,40\n');
      final soap = prices.products.single;
      expect((soap.sellingPrice, soap.purchasePrice), (30, 0));
      expect((soap.quantity, soap.printedMrp), (0, 35));
      // Nothing is made up for the row without a price.
      expect(prices.errors.single.message, 'Selling price is required');
      expect(prices.warnings.single, contains('no purchase price'));

      final stock = await list('Item,Qty,Cost\nSoap,,20\nTea,2,0\n');
      expect(stock.products.single.quantity, 0);
      expect(stock.rows.single.priced, isFalse);
      expect(stock.errors.single.row, 3);

      await expectLater(list('Item,Qty\nSoap,3\n'), throwsException);
      await expectLater(csv('Item,Rate\nSoap,30\n'), throwsException);
    },
  );

  test('Hindi headings, numbers and units are read', () async {
    final bill = await csv('क्र.,माल का नाम,नग,भाव,रकम\n1,साबुन,१२,32,384\n');
    expect(bill.products.single.name, 'साबुन');
    expect(bill.products.single.quantity, 12);
    expect(bill.products.single.purchasePrice, 32);
    // The same letter with and without its dot, in both ways of writing it.
    for (final cost in ['ख़रीद मूल्य', 'ख\u093cरीद मूल्य', 'खरीद मूल्य']) {
      final items = await list(
        'नाम,मात्रा,$cost,बिक्री मूल्य\nचावल,25 किलो,40,₹ 52\n',
      );
      final rice = items.products.single;
      expect((rice.quantity, rice.purchasePrice), (25, 40));
      expect(rice.sellingPrice, 52);
    }
  });

  test('dates are day first, and a month alone is its last day', () {
    for (final (text, date) in [
      ('2026-12-24', DateTime(2026, 12, 24)),
      ('24/12/2026', DateTime(2026, 12, 24)),
      ('24-12-26', DateTime(2026, 12, 24)),
      ('4.5.2027', DateTime(2027, 5, 4)),
      ('12/27', DateTime(2027, 12, 31)),
      ('2/2028', DateTime(2028, 2, 29)),
      ('12/24/2026', null),
      ('31/02/2027', null),
      ('13/27', null),
      ('05/11', null),
      ('46380', null),
      ('24/12-2026', null),
    ]) {
      expect(CsvImporter.parseDay(text), date, reason: text);
    }
  });

  test('a total is not an item, and GST may have a percent sign', () async {
    final result = await list('Item,Rate,GST\nSoap,30,18%\nGrand Total,900,\n');
    expect(result.products.single.gstPercent, 18);
    expect(result.errors.single.message, contains('looks like a total'));
  });

  test('chosen columns read every row as written', () async {
    Future<ImportFile> file(String text, {required bool itemList}) =>
        CsvImporter.readFile(
          Uint8List.fromList(utf8.encode(text)),
          fileName: 'a.csv',
          itemList: itemList,
        );
    final tally = await file(
      'Shree Kirana\nParticulars;Closing Balance;Avg. Cost\nSalt;40 Pcs;21.50\n',
      itemList: true,
    );
    expect(CsvImporter.findColumns(tally), isNull);
    final salt = CsvImporter.parseColumns(
      tally,
      const ColumnChoice(1, {
        'product_name': 0,
        'quantity': 1,
        'purchase_price': 2,
      }),
    ).products.single;
    expect((salt.quantity, salt.purchasePrice), (40, 21.5));

    final bare = await file('Sugar,25,44\nRice,50,52\n', itemList: false);
    final result = CsvImporter.parseColumns(
      bare,
      const ColumnChoice(null, {
        'product_name': 0,
        'quantity': 1,
        'purchase_price': 2,
      }),
    );
    expect(result.rows.map((r) => r.number), [1, 2]);
    expect(result.products.map((p) => p.purchasePrice), [44, 52]);
  });

  test('a formula cell gives its saved result', () async {
    final archive = ZipDecoder().decodeBytes(_formulaXlsx());
    expect(archive.findFile('xl/worksheets/sheet1.xml'), isNotNull);
    final result = await CsvImporter.parseBytesDetailed(
      _formulaXlsx(),
      fileName: 'bill.xlsx',
    );
    expect(
      result.errors.single.message,
      contains('Purchase price is required'),
    );
    expect(result.products.single.purchasePrice, 25);
  });

  test('parses xlsx product rows from bytes', () async {
    final bytes = _xlsxBytes([
      [
        'product_code',
        'product_name',
        'category',
        'purchase_price',
        'selling_price',
        'quantity',
        'unit',
      ],
      ['A1', 'Notebook', 'Stationery', 40, 55.5, 12, 'pcs'],
      ['B2', 'Pen', 'Stationery', 7, 10, 40, 'box'],
    ]);

    final products = await CsvImporter.parseBytes(
      bytes,
      fileName: 'products.xlsx',
    );

    expect(products, hasLength(2));
    expect(products.first.itemCode, 'A1');
    expect(products.first.name, 'Notebook');
    expect(products.first.category, 'Stationery');
    expect(products.first.purchasePrice, 40);
    expect(products.first.mrp, 55.5);
    expect(products.first.sellingPrice, 55.5);
    expect(products.first.quantity, 12);
    expect(products.first.unit, 'pcs');
    expect(products.first.supplier, isNull);
    expect(products.first.source, ProductSource.imported);
  });

  test('requires exact standard column names', () async {
    final bytes = _xlsxBytes([
      ['Item Code', 'Product Name', 'MRP', 'Qty'],
      ['SKU-1', 'Rice Bag', 899, 3],
    ]);

    expect(
      () => CsvImporter.parseBytes(
        bytes,
        fileName: 'picked-temp-file',
        extension: 'xlsx',
      ),
      throwsA(
        isA<Exception>()
            .having(
              (e) => e.toString(),
              'missing columns',
              contains('Missing required column(s)'),
            )
            .having(
              (e) => e.toString(),
              'standard columns',
              contains('product_name, quantity, purchase_price'),
            ),
      ),
    );
  });

  test('without a selling price an item sells at cost', () async {
    final csv = utf8.encode(
      'product_name,quantity,purchase_price,category\n'
      'Auto Price Item,3,20,Stationery\n',
    );

    final products = await CsvImporter.parseBytes(
      Uint8List.fromList(csv),
      fileName: 'products.csv',
    );

    expect(products, hasLength(1));
    expect(products.single.name, 'Auto Price Item');
    expect(products.single.purchasePrice, 20);
    expect(products.single.sellingPrice, 20);
  });

  test('falls back when package decoder crashes on workbook XML', () async {
    final products = await CsvImporter.parseBytes(
      _xlsxWithBrokenSharedString(),
      fileName: 'products.xlsx',
    );

    expect(products, hasLength(1));
    expect(products.single.itemCode, 'SKU-9');
    expect(products.single.name, 'Sugar');
    expect(products.single.purchasePrice, 35);
    expect(products.single.mrp, 48);
    expect(products.single.quantity, 6);
  });

  test('reports unsupported legacy xls files clearly', () async {
    expect(
      () => CsvImporter.parseBytes(
        Uint8List.fromList([1, 2, 3]),
        fileName: 'products.xls',
      ),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Old .xls files are not supported'),
        ),
      ),
    );
  });

  test('reports bad import rows instead of silently skipping them', () async {
    final csv = utf8.encode(
      'product_name,quantity,purchase_price,selling_price\n'
      'Good Item,2,8,10\n'
      'Bad Price,1,abc,12\n'
      'Bad Quantity,-3,10,20\n',
    );

    expect(
      () => CsvImporter.parseBytes(
        Uint8List.fromList(csv),
        fileName: 'products.csv',
      ),
      throwsA(
        isA<Exception>()
            .having((e) => e.toString(), 'bad price', contains('Row 3'))
            .having(
              (e) => e.toString(),
              'bad quantity',
              contains('Row 4: Quantity cannot be negative'),
            ),
      ),
    );
  });

  test('CSV keeps codes as text and reads Indian amounts', () async {
    const csv =
        'product_code,barcode,product_name,purchase_price,selling_price,quantity,unit\n'
        '00042,0089012345,Atta 5kg,Rs.250,"₹ 1,250.00 /-",2.5 kg,kg\n';
    final products = await CsvImporter.parseBytes(
      Uint8List.fromList(utf8.encode(csv)),
      fileName: 'purchase.csv',
    );
    final atta = products.single;
    expect(atta.productCode, '00042');
    expect(atta.barcode, '0089012345');
    expect(atta.purchasePrice, 250);
    expect(atta.sellingPrice, 1250);
    expect(atta.quantity, 2.5);
  });

  test('a unit written in the quantity is read, unless a column gives it', () {
    for (final (raw, unit) in [
      ('40 Pcs', 'Pcs'),
      ('2.5kg', 'kg'),
      ('1,200 Nos.', 'Nos'),
      ('१० किलो', 'किलो'),
      ('40', null),
      ('250/-', null),
      ('250 rs', null),
      (null, null),
    ]) {
      expect(CsvImporter.quantityUnit(raw), unit, reason: raw);
    }
  });

  test('Tally quantities carry their unit into the item', () async {
    Future<List<(double, String?)>> read(String csv) async {
      final found = await CsvImporter.parseBytesDetailed(
        Uint8List.fromList(utf8.encode(csv)),
        fileName: 'stock.csv',
        itemList: true,
      );
      return [for (final p in found.products) (p.quantity, p.unit)];
    }

    expect(await read('Item,Qty,Rate\nSalt,40 Pcs,21\nRice,5,60\n'), [
      (40, 'Pcs'),
      (5, null),
    ]);
    // The unit column is the clearer one. An empty cell in it says nothing.
    expect(
      await read('Item,Qty,Unit,Rate\nSalt,40 Pcs,Box,21\nRice,5 kg,,60\n'),
      [(40, 'Box'), (5, 'kg')],
    );
  });

  test('parseIndianNumber accepts real-world formats and rejects junk', () {
    expect(CsvImporter.parseIndianNumber('Rs.250'), 250);
    expect(CsvImporter.parseIndianNumber('rs 99.5'), 99.5);
    expect(CsvImporter.parseIndianNumber('INR 1,25,000'), 125000);
    expect(CsvImporter.parseIndianNumber('250/-'), 250);
    expect(CsvImporter.parseIndianNumber('10 pcs'), 10);
    expect(CsvImporter.parseIndianNumber('-3'), -3);
    expect(CsvImporter.parseIndianNumber('12abc34'), isNull);
    expect(CsvImporter.parseIndianNumber('abc'), isNull);
  });
}

Uint8List _xlsxBytes(List<List<Object?>> rows) {
  final excel = xl.Excel.createExcel();
  final sheet = excel['Products'];
  excel.delete('Sheet1');

  for (final row in rows) {
    sheet.appendRow(row.map(_cellValue).toList());
  }

  return Uint8List.fromList(excel.save()!);
}

xl.CellValue? _cellValue(Object? value) {
  if (value == null) return null;
  if (value is int) return xl.IntCellValue(value);
  if (value is double) return xl.DoubleCellValue(value);
  if (value is bool) return xl.BoolCellValue(value);
  return xl.TextCellValue(value.toString());
}

Uint8List _xlsxWithBrokenSharedString() {
  final archive = Archive();
  _addTextFile(archive, '[Content_Types].xml', '''
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
</Types>
''');
  _addTextFile(archive, 'xl/workbook.xml', '''
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
    xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Products" sheetId="1" r:id="rId1"/>
  </sheets>
</workbook>
''');
  _addTextFile(archive, 'xl/_rels/workbook.xml.rels', '''
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1"
      Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet"
      Target="worksheets/sheet1.xml"/>
</Relationships>
''');
  _addTextFile(archive, 'xl/worksheets/sheet1.xml', '''
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>
    <row r="1">
      <c r="A1" t="inlineStr"><is><t>product_code</t></is></c>
      <c r="B1" t="inlineStr"><is><t>product_name</t></is></c>
      <c r="C1" t="inlineStr"><is><t>quantity</t></is></c>
      <c r="D1" t="inlineStr"><is><t>purchase_price</t></is></c>
      <c r="E1" t="inlineStr"><is><t>selling_price</t></is></c>
    </row>
    <row r="2">
      <c r="A2" t="inlineStr"><is><t>SKU-9</t></is></c>
      <c r="B2" t="inlineStr"><is><t>Sugar</t></is></c>
      <c r="C2"><v>6</v></c>
      <c r="D2"><v>35</v></c>
      <c r="E2"><v>48</v></c>
    </row>
    <row r="100">
      <c r="Z100" t="s"><v>99</v></c>
    </row>
  </sheetData>
</worksheet>
''');

  return Uint8List.fromList(ZipEncoder().encode(archive)!);
}

void _addTextFile(Archive archive, String path, String content) {
  final bytes = utf8.encode(content);
  archive.addFile(ArchiveFile(path, bytes.length, bytes));
}

/// Excel saves a formula with its last result. The second row has none, as in
/// a file made by a program that never calculated it.
Uint8List _formulaXlsx() {
  final book = xl.Excel.createExcel();
  final sheet = book['Sheet1'];
  sheet.appendRow([
    xl.TextCellValue('Item'),
    xl.TextCellValue('Qty'),
    xl.TextCellValue('Cost'),
  ]);
  for (final name in ['Soap', 'Tea']) {
    sheet.appendRow([
      xl.TextCellValue(name),
      xl.IntCellValue(4),
      const xl.FormulaCellValue('100/4'),
    ]);
  }
  final source = ZipDecoder().decodeBytes(book.encode()!);
  final result = Archive();
  for (final file in source.files) {
    if (file.name == 'xl/worksheets/sheet1.xml') {
      final text = utf8.decode(file.content as List<int>);
      final withResult = text.replaceFirst(
        RegExp(r'<f>100/4</f>(<v>[^<]*</v>|<v/>)?'),
        '<f>100/4</f><v>25</v>',
      );
      expect(withResult, isNot(text));
      _addTextFile(result, file.name, withResult);
    } else {
      final content = file.content as List<int>;
      result.addFile(ArchiveFile(file.name, content.length, content));
    }
  }
  return Uint8List.fromList(ZipEncoder().encode(result)!);
}
