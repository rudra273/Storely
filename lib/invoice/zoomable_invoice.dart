import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Rendered invoice [pages], one under the other: scroll, or pinch to zoom.
/// [onZoomChanged] lets a surrounding [PageView] stop swiping while zoomed.
class ZoomableInvoice extends StatefulWidget {
  final List<ui.Image> pages;
  final ValueChanged<bool> onZoomChanged;

  const ZoomableInvoice({
    super.key,
    required this.pages,
    required this.onZoomChanged,
  });

  @override
  State<ZoomableInvoice> createState() => _ZoomableInvoiceState();
}

class _ZoomableInvoiceState extends State<ZoomableInvoice> {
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
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, image) in widget.pages.indexed)
                Padding(
                  padding: EdgeInsets.only(top: index == 0 ? 0 : AppSpacing.md),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.separator),
                    ),
                    child: AspectRatio(
                      aspectRatio: image.width / image.height,
                      child: RawImage(
                        image: image,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
