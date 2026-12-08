import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../invoice/invoice_paper.dart';
import '../../../invoice/invoice_preview.dart';
import '../../../invoice/sample_invoice.dart';
import '../../../models/bill_settings.dart';
import '../../../models/shop_profile.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/pdf_theme.dart';

/// Gallery thumbnails: each real template drawn with the sample bill, built
/// in a background isolate one at a time, rasterised small and kept for the
/// rest of the session.
class TemplateThumbnails {
  const TemplateThumbnails._();

  static const _maxCached = 40;
  static const _widthPixels = 280.0;
  static final _cache = <String, Future<ui.Image?>>{};
  static Future<void> _queue = Future<void>.value();
  static Future<StorelyPdfFonts>? _fonts;
  static Future<bool>? _canRaster;

  /// The thumbnail for [templateId] on [paper], tinted [themeColor] when the
  /// template uses colour. Null when the platform can't rasterise PDFs.
  static Future<ui.Image?> load({
    required String templateId,
    required InvoicePaper paper,
    required String? themeColor,
    required ShopProfile? shop,
  }) {
    final key = '${paper.setting}|$templateId|${themeColor ?? '-'}';
    final cached = _cache[key];
    if (cached != null) return cached;
    if (_cache.length >= _maxCached) _cache.clear();
    final settings = BillSettings(
      paperSize: paper.setting,
      invoiceTemplate: paper.isThermal
          ? BillSettings.defaultInvoiceTemplate
          : templateId,
      thermalTemplate: paper.isThermal
          ? templateId
          : BillSettings.defaultThermalTemplate,
      themeColor: themeColor,
    );
    final future = _serial(() => _render(settings, shop, paper));
    _cache[key] = future;
    future.then((image) {
      if (image == null) _cache.remove(key); // try again next time
    });
    return future;
  }

  static Future<T> _serial<T>(Future<T> Function() job) {
    final result = _queue.then((_) => job());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  static Future<ui.Image?> _render(
    BillSettings settings,
    ShopProfile? shop,
    InvoicePaper paper,
  ) async {
    try {
      final canRaster = await (_canRaster ??= Printing.info().then(
        (info) => info.canRaster,
      ));
      if (!canRaster) return null;
      final fonts = await (_fonts ??= storelyPdfFonts());
      final bytes = await InvoicePreview.renderInBackground(
        bill: SampleInvoice.bill(),
        shop: SampleInvoice.shopFrom(shop),
        settings: settings,
        paper: paper,
        fonts: fonts,
      );
      final raster = await Printing.raster(
        bytes,
        pages: const [0],
        dpi: _widthPixels / _widthInches(paper),
      ).first;
      return raster.toImage();
    } catch (_) {
      _fonts = null;
      _canRaster = null;
      return null;
    }
  }

  static double _widthInches(InvoicePaper paper) => switch (paper) {
    InvoicePaper.a4 => 8.27,
    InvoicePaper.a5 => 5.83,
    InvoicePaper.mm80 => 72 / 25.4,
    InvoicePaper.mm58 => 48 / 25.4,
  };
}

/// One thumbnail: a grey skeleton while it renders, then the top of the
/// page; a plain icon when previews aren't available.
class TemplateThumbnail extends StatefulWidget {
  final String templateId;
  final InvoicePaper paper;
  final String? themeColor;
  final ShopProfile? shop;

  const TemplateThumbnail({
    super.key,
    required this.templateId,
    required this.paper,
    required this.themeColor,
    required this.shop,
  });

  @override
  State<TemplateThumbnail> createState() => _TemplateThumbnailState();
}

class _TemplateThumbnailState extends State<TemplateThumbnail> {
  ui.Image? _image;
  bool _done = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(TemplateThumbnail old) {
    super.didUpdateWidget(old);
    if (old.templateId != widget.templateId ||
        old.paper != widget.paper ||
        old.themeColor != widget.themeColor) {
      _load();
    }
  }

  @override
  void dispose() {
    _generation++;
    super.dispose();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final image = await TemplateThumbnails.load(
      templateId: widget.templateId,
      paper: widget.paper,
      themeColor: widget.themeColor,
      shop: widget.shop,
    );
    if (!mounted || generation != _generation) return;
    setState(() {
      _image = image; // cached images are shared, never disposed here
      _done = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image != null) {
      return ColoredBox(
        color: AppColors.surface, // paper is white in either theme
        child: RawImage(
          image: image,
          fit: BoxFit.fitWidth,
          alignment: Alignment.topCenter,
          filterQuality: FilterQuality.medium,
        ),
      );
    }
    if (!_done) {
      return ColoredBox(
        color: AppColors.cardBorderOf(context).withValues(alpha: 0.6),
      );
    }
    return ColoredBox(
      color: AppColors.softFillOf(context),
      child: Center(
        child: Icon(
          widget.paper.isThermal
              ? Icons.receipt_outlined
              : Icons.description_outlined,
          color: AppColors.secondaryLabelOf(context),
        ),
      ),
    );
  }
}
