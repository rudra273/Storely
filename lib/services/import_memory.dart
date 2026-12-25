import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/csv_importer.dart';

/// What this phone remembers about one shop's imports: the columns the owner
/// confirmed for a file's headings, and which lists were saved. It keeps
/// headings, column numbers and hashes, never a row.
class ImportMemory {
  final String shopId;
  const ImportMemory(this.shopId);

  static const _files = 20, _lists = 100, _headerRows = 20;
  String get _columnsKey => 'storely_import_columns.$shopId';
  String get _savedKey => 'storely_saved_lists.$shopId';

  static List<String> _headings(ImportFile file, int row) {
    final cells = [
      for (var c = 0; c < file.rows[row].length; c++)
        String.fromCharCodes(file.cell(row, c).runes.take(80)),
    ];
    while (cells.isNotEmpty && cells.last.isEmpty) {
      cells.removeLast();
    }
    return cells;
  }

  static String _id(ImportFile file, List<String> headings) =>
      jsonEncode([file.purchase ? 'purchase' : 'items', headings]);

  Future<Map<String, dynamic>> _columns(SharedPreferences prefs) async {
    try {
      return jsonDecode(prefs.getString(_columnsKey) ?? '{}')
          as Map<String, dynamic>;
    } catch (_) {
      return {}; // Only a shortcut: the owner chooses again.
    }
  }

  /// The columns chosen before for a file with exactly these headings.
  Future<ColumnChoice?> columnsFor(ImportFile file) async {
    final known = await _columns(await SharedPreferences.getInstance());
    for (var i = 0; i < file.rows.length && i < _headerRows; i++) {
      if (file.isBlank(i)) continue;
      final headings = _headings(file, i);
      if (known[_id(file, headings)] case final Map<String, dynamic> columns
          when columns.values.every((c) => c is int && c < file.width)) {
        return ColumnChoice(i, columns.cast<String, int>());
      }
    }
    return null;
  }

  Future<void> keepColumns(ImportFile file, ColumnChoice choice) async {
    final header = choice.header;
    if (header == null) return;
    final prefs = await SharedPreferences.getInstance();
    final known = await _columns(prefs);
    final id = _id(file, _headings(file, header));
    known
      ..remove(id)
      ..[id] = choice.columns;
    while (known.length > _files) {
      known.remove(known.keys.first);
    }
    await prefs.setString(_columnsKey, jsonEncode(known));
  }

  Future<bool> wasSaved(Iterable<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_savedKey) ?? const [];
    return keys.any(saved.contains);
  }

  Future<void> keepSaved(Iterable<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = {...?prefs.getStringList(_savedKey), ...keys}.toList();
    await prefs.setStringList(
      _savedKey,
      saved.sublist(saved.length > _lists ? saved.length - _lists : 0),
    );
  }
}
