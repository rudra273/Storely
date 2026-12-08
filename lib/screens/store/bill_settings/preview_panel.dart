import 'package:flutter/material.dart';

import '../../../invoice/invoice_preview.dart';
import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../models/shop_profile.dart';
import '../../../theme/app_theme.dart';
import 'full_screen_preview.dart';

/// The live preview pinned above the settings: the real invoice for a
/// sample bill, re-rendered as settings change.
class BillPreviewPanel extends StatelessWidget {
  final BillSettings settings;
  final ShopProfile? shop;
  final double height;

  /// The shop's next invoice number, shown on the sample bill.
  final String? sampleNumber;

  const BillPreviewPanel({
    super.key,
    required this.settings,
    required this.shop,
    required this.height,
    this.sampleNumber,
  });

  void _openFullScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FullScreenInvoicePreview(
          settings: settings,
          shop: shop,
          sampleNumber: sampleNumber,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Container(
      color: AppColors.softFillOf(context),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                l10n.bsPreview.toUpperCase(),
                style: AppText.caption.copyWith(
                  color: AppColors.secondaryLabelOf(context),
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                key: const ValueKey('bill-preview-full-screen'),
                onPressed: () => _openFullScreen(context),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.open_in_full_rounded, size: 16),
                label: Text(l10n.bsFullScreen),
              ),
            ],
          ),
          InvoicePreview(
            settings: settings,
            shop: shop,
            sampleNumber: sampleNumber,
            height: height,
            debounce: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}
