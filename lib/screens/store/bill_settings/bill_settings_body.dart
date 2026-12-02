import 'package:flutter/material.dart';

import '../../../invoice/invoice_paper.dart';
import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../models/shop_profile.dart';
import '../../../theme/app_theme.dart';
import 'bill_settings_form.dart';
import 'content_sections.dart';
import 'footer_print_sections.dart';
import 'numbering_card.dart';
import 'settings_rows.dart';
import 'template_choice.dart';
import 'template_gallery.dart';
import 'theme_color_picker.dart';
import 'totals_payment_sections.dart';

/// The scrolling settings under the preview: design first (paper, template,
/// colour), then numbering, then short show/hide sections.
class BillSettingsBody extends StatelessWidget {
  final BillSettings settings;
  final InvoiceSeriesSettings series;
  final ShopProfile? shop;
  final BillSettingsForm form;
  final ValueChanged<BillSettings> onChanged;
  final ValueChanged<InvoiceSeriesSettings> onSeriesChanged;
  final VoidCallback onTyped;
  final VoidCallback onPickLogo;
  final VoidCallback onPickSignature;

  const BillSettingsBody({
    super.key,
    required this.settings,
    required this.series,
    required this.shop,
    required this.form,
    required this.onChanged,
    required this.onSeriesChanged,
    required this.onTyped,
    required this.onPickLogo,
    required this.onPickSignature,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final thermal = InvoicePaper.parse(settings.paperSize).isThermal;
    final template = TemplateChoice.selected(settings);
    return ListView(
      key: const ValueKey('bill-settings-list'),
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xxl,
      ),
      children: [
        BillSettingsHeader(
          l10n.bsDesign,
          subtitle: thermal ? l10n.bsDesignThermalHint : l10n.bsDesignHint,
        ),
        const SizedBox(height: AppSpacing.xs),
        TemplateGallery(settings: settings, shop: shop, onChanged: onChanged),
        if (template.usesThemeColor) ...[
          BillSettingsHeader(l10n.bsThemeColor),
          BillSettingsField(
            child: ThemeColorPicker(
              value: settings.themeColor,
              onChanged: (hex) => onChanged(
                hex == null
                    ? settings.copyWith(clearThemeColor: true)
                    : settings.copyWith(themeColor: hex),
              ),
            ),
          ),
        ],
        BillSettingsHeader(l10n.bsInvoiceNumbering),
        const SizedBox(height: AppSpacing.xs),
        NumberingCard(
          form: form,
          series: series,
          onSeriesChanged: onSeriesChanged,
          onTyped: onTyped,
        ),
        BusinessDetailsSection(
          settings: settings,
          onChanged: onChanged,
          onPickLogo: onPickLogo,
          onPickSignature: onPickSignature,
        ),
        PartyDetailsSection(settings: settings, onChanged: onChanged),
        ItemColumnsSection(settings: settings, onChanged: onChanged),
        TotalsTaxSection(settings: settings, onChanged: onChanged),
        PaymentSection(settings: settings, form: form, onChanged: onChanged),
        FooterSection(settings: settings, form: form, onChanged: onChanged),
        PrintSection(settings: settings, onChanged: onChanged),
      ],
    );
  }
}
