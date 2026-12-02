import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Every stream in a PDF, inflated when Flate-compressed (exactly /Length
/// bytes each), as Latin-1 text.
List<String> _streams(Uint8List bytes) {
  final raw = latin1.decode(bytes);
  final out = <String>[];
  final header = RegExp(r'<<([^>]*?)/Length (\d+)([^>]*)>>\s*stream\r?\n');
  for (final m in header.allMatches(raw)) {
    final length = int.parse(m.group(2)!);
    final data = bytes.sublist(m.end, m.end + length);
    final dict = '${m.group(1)}${m.group(3)}';
    try {
      out.add(
        dict.contains('FlateDecode')
            ? latin1.decode(ZLibCodec().decode(data))
            : latin1.decode(data),
      );
    } catch (_) {
      // Not a stream we can read (an image, say).
    }
  }
  return out;
}

/// The words a PDF draws, joined by single spaces, in drawing order. Only
/// for PDFs made with the pdf package's built-in (Helvetica) fonts, whose
/// text is stored as readable strings; characters outside Latin-1 (₹,
/// Hindi) are not drawn by those fonts and so are missing here.
String pdfText(Uint8List bytes) {
  final word = RegExp(r'\[\(((?:[^()\\]|\\.)*)\)\]TJ');
  return [
    for (final stream in _streams(bytes))
      for (final m in word.allMatches(stream))
        m.group(1)!.replaceAllMapped(RegExp(r'\\(.)'), (e) => e[1]!),
  ].join(' ');
}

/// Number of pages in a PDF.
int pdfPageCount(Uint8List bytes) => RegExp(
  r'/Type\s*/Page(?![a-zA-Z])',
).allMatches(latin1.decode(bytes)).length;
