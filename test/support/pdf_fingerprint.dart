import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// A PDF with every Flate stream inflated and the per-run values (document
/// ID, creation date) blanked, so two renders of the same layout compare
/// equal byte for byte. Content streams hold every glyph, position, line and
/// colour, so equal output here means the page draws exactly the same.
String normalizedPdf(Uint8List bytes) {
  final raw = latin1.decode(bytes);
  final out = StringBuffer();
  var pos = 0;
  final streamStart = RegExp(r'stream\r?\n');
  while (true) {
    final match = streamStart.firstMatch(raw.substring(pos));
    if (match == null) break;
    final dataStart = pos + match.end;
    final end = raw.indexOf('endstream', dataStart);
    if (end < 0) break;
    out.write(raw.substring(pos, dataStart));
    final data = bytes.sublist(dataStart, end);
    try {
      out.write(latin1.decode(ZLibCodec().decode(data)));
    } catch (_) {
      out.write(raw.substring(dataStart, end));
    }
    pos = end;
  }
  out.write(raw.substring(pos));
  return out
      .toString()
      .replaceAll(RegExp(r'/CreationDate\s*\([^)]*\)'), '/CreationDate()')
      .replaceAll(RegExp(r'/ModDate\s*\([^)]*\)'), '/ModDate()')
      .replaceAll(
        RegExp(r'/ID\s*\[\s*<[0-9a-fA-F]*>\s*<[0-9a-fA-F]*>\s*\]'),
        '/ID[]',
      )
      // Cross-reference data is derived from byte offsets of the compressed
      // file; the inflated objects above already pin the content.
      .replaceAll(RegExp(r'/Type\s*/XRef[\s\S]*?endstream'), '/Type/XRef')
      .replaceAll(RegExp(r'startxref\s*\d+'), 'startxref');
}

String pdfFingerprint(Uint8List bytes) =>
    sha256.convert(latin1.encode(normalizedPdf(bytes))).toString();

String bytesFingerprint(List<int> bytes) => sha256.convert(bytes).toString();
