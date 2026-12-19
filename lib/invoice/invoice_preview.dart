import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../models/bill.dart';
import '../models/bill_settings.dart';
import '../models/shop_profile.dart';
import '../theme/app_theme.dart';
import '../utils/pdf_theme.dart';
import 'invoice_renderer.dart';
import 'invoice_view.dart';
import 'sample_invoice.dart';

/// The real invoice, previewed: the same PDF that is shared or printed,
/// rasterised to an image. Re-renders (debounced) when the settings, bill,
/// shop or paper change, and keeps the last image on screen meanwhile.
class InvoicePreview extends StatefulWidget {
  final BillSettings settings;

  /// The bill to show; null shows [SampleInvoice.bill].
  final Bill? bill;
  final ShopProfile? shop;

  /// Invoice number for the sample bill (ignored when [bill] is set).
  final String? sampleNumber;

  /// Paper to preview; null uses [BillSettings.paperSize].
  final String? paper;
  final double height;
  final Duration debounce;

  const InvoicePreview({
    super.key,
    required this.settings,
    this.bill,
    this.shop,
    this.sampleNumber,
    this.paper,
    this.height = 240,
    this.debounce = const Duration(milliseconds: 350),
  });

  /// Builds the invoice PDF in a background isolate (the platform then
  /// rasterises it natively), so typing in settings never stutters.
  static Future<Uint8List> renderInBackground({
    required Bill bill,
    required ShopProfile? shop,
    required BillSettings settings,
    required InvoicePaper paper,
    required StorelyPdfFonts fonts,
  }) => Isolate.run(
    () => InvoiceRenderer.render(
      InvoiceView.build(
        bill: bill,
        shop: shop,
        settings: settings,
        paper: paper,
      ),
      fonts: fonts,
    ),
  );

  /// Every page of [bill]'s invoice as images [widthPixels] wide, on the paper
  /// [settings] choose. The caller disposes them. Throws when the platform
  /// cannot draw PDFs.
  static Future<List<ui.Image>> rasterPages({
    required Bill bill,
    required ShopProfile? shop,
    required BillSettings settings,
    double widthPixels = 1000,
  }) async {
    final info = await Printing.info();
    if (!info.canRaster) throw StateError('PDF raster is not available');
    final paper = InvoicePaper.parse(settings.paperSize);
    final bytes = await renderInBackground(
      bill: bill,
      shop: shop,
      settings: settings,
      paper: paper,
      fonts: await storelyPdfFonts(),
    );
    final images = <ui.Image>[];
    try {
      await for (final raster in Printing.raster(
        bytes,
        dpi: widthPixels / _InvoicePreviewState._widthInches(paper),
      )) {
        images.add(await raster.toImage());
      }
    } catch (_) {
      for (final image in images) {
        image.dispose();
      }
      rethrow;
    }
    return images;
  }

  @override
  State<InvoicePreview> createState() => _InvoicePreviewState();
}

class _InvoicePreviewState extends State<InvoicePreview> {
  /// Raster width in pixels; sharp on phones without a huge bitmap.
  static const _targetPixels = 900.0;
  static Future<StorelyPdfFonts>? _fonts;

  /// Whether the platform can rasterise PDFs (asked once; a raster request
  /// to a platform without the plugin would never answer).
  static Future<bool>? _canRaster;

  Timer? _debounce;
  ui.Image? _image;
  bool _loading = true;
  bool _failed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _debounce = Timer(Duration.zero, _render);
  }

  @override
  void didUpdateWidget(InvoicePreview old) {
    super.didUpdateWidget(old);
    if (identical(old.settings, widget.settings) &&
        identical(old.bill, widget.bill) &&
        identical(old.shop, widget.shop) &&
        old.sampleNumber == widget.sampleNumber &&
        old.paper == widget.paper) {
      return;
    }
    _debounce?.cancel();
    _debounce = Timer(widget.debounce, _render);
    if (!_loading) setState(() => _loading = true);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _generation++;
    _image?.dispose();
    super.dispose();
  }

  Future<void> _render() async {
    final generation = ++_generation;
    final settings = widget.settings;
    final bill = widget.bill ?? SampleInvoice.bill(number: widget.sampleNumber);
    final shop = widget.bill == null
        ? SampleInvoice.shopFrom(widget.shop)
        : widget.shop;
    final paper = InvoicePaper.parse(widget.paper ?? settings.paperSize);
    try {
      final fonts = await (_fonts ??= storelyPdfFonts());
      final bytes = await InvoicePreview.renderInBackground(
        bill: bill,
        shop: shop,
        settings: settings,
        paper: paper,
        fonts: fonts,
      );
      if (!mounted || generation != _generation) return;
      final canRaster = await (_canRaster ??= Printing.info().then(
        (info) => info.canRaster,
      ));
      if (!canRaster) throw StateError('PDF raster is not available');
      if (!mounted || generation != _generation) return;
      final raster = await Printing.raster(
        bytes,
        pages: const [0],
        dpi: _dpi(paper),
      ).first;
      final image = await raster.toImage();
      if (!mounted || generation != _generation) {
        image.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = image;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      _fonts = null; // retry loading next time if that was what failed
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  static double _widthInches(InvoicePaper paper) => switch (paper) {
    InvoicePaper.a4 => 8.27,
    InvoicePaper.a5 => 5.83,
    InvoicePaper.mm80 => 72 / 25.4,
    InvoicePaper.mm58 => 48 / 25.4,
  };

  static double _dpi(InvoicePaper paper) => _targetPixels / _widthInches(paper);

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          Positioned.fill(
            child: image == null
                ? _PreviewPlaceholder(failed: _failed && !_loading)
                : _PreviewPage(image: image),
          ),
          if (_loading && image != null)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }
}

/// The rendered page on white (a PDF page is white in either app theme).
class _PreviewPage extends StatelessWidget {
  final ui.Image image;

  const _PreviewPage({required this.image});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.smRadius,
        border: Border.all(color: AppColors.separator),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs),
        child: SingleChildScrollView(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              return RawImage(
                image: image,
                width: width,
                height: width * image.height / image.width,
                fit: BoxFit.contain,
                filterQuality: FilterQuality.medium,
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PreviewPlaceholder extends StatelessWidget {
  final bool failed;

  const _PreviewPlaceholder({required this.failed});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceOf(context),
        borderRadius: AppRadius.smRadius,
        border: Border.all(color: AppColors.cardBorderOf(context)),
      ),
      child: Center(
        child: failed
            ? Text(
                'Preview unavailable',
                style: AppText.caption.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                ),
              )
            : const SizedBox.square(
                dimension: AppSpacing.xl,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
      ),
    );
  }
}
