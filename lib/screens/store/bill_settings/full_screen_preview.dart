import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../invoice/invoice_paper.dart';
import '../../../invoice/invoice_preview.dart';
import '../../../invoice/sample_invoice.dart';
import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../models/shop_profile.dart';
import '../../../theme/app_theme.dart';
import '../../../utils/pdf_theme.dart';

/// Every page of the sample invoice, full screen: pinch to zoom, swipe
/// between pages (copies print as extra pages).
class FullScreenInvoicePreview extends StatefulWidget {
  final BillSettings settings;
  final ShopProfile? shop;

  /// Invoice number for the sample bill.
  final String? sampleNumber;

  const FullScreenInvoicePreview({
    super.key,
    required this.settings,
    required this.shop,
    this.sampleNumber,
  });

  @override
  State<FullScreenInvoicePreview> createState() =>
      _FullScreenInvoicePreviewState();
}

class _FullScreenInvoicePreviewState extends State<FullScreenInvoicePreview> {
  static const _widthPixels = 1200.0;

  final _pages = PageController();
  final List<ui.Image> _images = [];
  bool _loading = true;
  bool _failed = false;
  bool _zoomed = false;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _render();
  }

  @override
  void dispose() {
    _pages.dispose();
    for (final image in _images) {
      image.dispose();
    }
    super.dispose();
  }

  Future<void> _render() async {
    final paper = InvoicePaper.parse(widget.settings.paperSize);
    try {
      final info = await Printing.info();
      if (!info.canRaster) throw StateError('PDF raster is not available');
      final bytes = await InvoicePreview.renderInBackground(
        bill: SampleInvoice.bill(number: widget.sampleNumber),
        shop: SampleInvoice.shopFrom(widget.shop),
        settings: widget.settings,
        paper: paper,
        fonts: await storelyPdfFonts(),
      );
      final widthInches = switch (paper) {
        InvoicePaper.a4 => 8.27,
        InvoicePaper.a5 => 5.83,
        InvoicePaper.mm80 => 72 / 25.4,
        InvoicePaper.mm58 => 48 / 25.4,
      };
      await for (final raster in Printing.raster(
        bytes,
        dpi: _widthPixels / widthInches,
      )) {
        final image = await raster.toImage();
        if (!mounted) {
          image.dispose();
          return;
        }
        setState(() => _images.add(image));
      }
      if (!mounted) return;
      setState(() => _loading = false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = _images.length;
    return Scaffold(
      backgroundColor: AppColors.softFillOf(context),
      appBar: AppBar(
        title: Text(l10n.bsPreview),
        actions: [
          if (count > 1)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: AppSpacing.lg),
                child: Text(l10n.bsPageOf(_page + 1, count)),
              ),
            ),
        ],
      ),
      body: count == 0
          ? Center(
              child: _failed
                  ? Text(
                      l10n.bsPreviewUnavailable,
                      style: AppText.body.copyWith(
                        color: AppColors.secondaryLabelOf(context),
                      ),
                    )
                  : const CircularProgressIndicator(),
            )
          : PageView.builder(
              controller: _pages,
              physics: _zoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              itemCount: count + (_loading ? 1 : 0),
              onPageChanged: (page) => setState(() => _page = page),
              itemBuilder: (context, index) => index >= count
                  ? const Center(child: CircularProgressIndicator())
                  : _ZoomablePage(
                      image: _images[index],
                      onZoomChanged: (zoomed) {
                        if (zoomed != _zoomed) {
                          setState(() => _zoomed = zoomed);
                        }
                      },
                    ),
            ),
    );
  }
}

class _ZoomablePage extends StatefulWidget {
  final ui.Image image;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomablePage({required this.image, required this.onZoomChanged});

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage> {
  final _transform = TransformationController();
  bool _zoomed = false;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _onInteractionEnd(ScaleEndDetails _) {
    final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed == _zoomed) return;
    setState(() => _zoomed = zoomed);
    widget.onZoomChanged(zoomed);
  }

  @override
  Widget build(BuildContext context) {
    final image = widget.image;
    return InteractiveViewer(
      transformationController: _transform,
      minScale: 1,
      maxScale: 5,
      panEnabled: _zoomed,
      onInteractionEnd: _onInteractionEnd,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.separator),
            ),
            child: AspectRatio(
              aspectRatio: image.width / image.height,
              child: RawImage(image: image, fit: BoxFit.contain),
            ),
          ),
        ),
      ),
    );
  }
}
