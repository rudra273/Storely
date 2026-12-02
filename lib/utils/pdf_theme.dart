import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;
import 'package:pdf/widgets.dart' as pw;

/// Fonts for Storely PDFs: Noto Sans (Latin + ₹) with a Noto Sans
/// Devanagari fallback so Hindi/Marathi names render.
Future<pw.ThemeData> storelyPdfTheme() async =>
    storelyPdfThemeFrom(await storelyPdfFonts());

/// The raw font files behind [storelyPdfTheme]. Plain bytes, so they can be
/// handed to a background isolate that builds the PDF there.
class StorelyPdfFonts {
  final ByteData regular;
  final ByteData bold;
  final ByteData devanagariRegular;
  final ByteData devanagariBold;

  const StorelyPdfFonts({
    required this.regular,
    required this.bold,
    required this.devanagariRegular,
    required this.devanagariBold,
  });
}

/// Loads the bundled font files (needs the Flutter binding: main isolate).
Future<StorelyPdfFonts> storelyPdfFonts() async {
  WidgetsFlutterBinding.ensureInitialized();
  Future<ByteData> font(String name) =>
      rootBundle.load('assets/fonts/$name.ttf');
  return StorelyPdfFonts(
    regular: await font('NotoSans-Regular'),
    bold: await font('NotoSans-Bold'),
    devanagariRegular: await font('NotoSansDevanagari-Regular'),
    devanagariBold: await font('NotoSansDevanagari-Bold'),
  );
}

/// The PDF theme from already-loaded fonts (safe in any isolate).
pw.ThemeData storelyPdfThemeFrom(StorelyPdfFonts fonts) =>
    pw.ThemeData.withFont(
      base: pw.Font.ttf(fonts.regular),
      bold: pw.Font.ttf(fonts.bold),
      fontFallback: [
        pw.Font.ttf(fonts.devanagariRegular),
        pw.Font.ttf(fonts.devanagariBold),
      ],
    );
