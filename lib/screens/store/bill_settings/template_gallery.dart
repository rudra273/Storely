import 'package:flutter/material.dart';

import '../../../invoice/invoice_paper.dart';
import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import '../../../models/shop_profile.dart';
import '../../../theme/app_theme.dart';
import 'template_choice.dart';
import 'template_thumbnails.dart';

/// Paper (A4 / A5 / Thermal, then roll width) above a horizontal strip of
/// real template thumbnails.
class TemplateGallery extends StatelessWidget {
  final BillSettings settings;
  final ShopProfile? shop;
  final ValueChanged<BillSettings> onChanged;

  const TemplateGallery({
    super.key,
    required this.settings,
    required this.shop,
    required this.onChanged,
  });

  static const _tileWidth = 104.0;
  static const _thumbHeight = 136.0;

  void _setPaper(String group) {
    final current = InvoicePaper.parse(settings.paperSize);
    final next = switch (group) {
      'thermal' when current.isThermal => current.setting,
      'thermal' => BillSettings.paper80mm,
      _ => group,
    };
    onChanged(settings.copyWith(paperSize: next));
  }

  void _select(TemplateChoice choice, bool thermal) {
    onChanged(
      thermal
          ? settings.copyWith(thermalTemplate: choice.id)
          : settings.copyWith(invoiceTemplate: choice.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final paper = InvoicePaper.parse(settings.paperSize);
    final thermal = paper.isThermal;
    final choices = TemplateChoice.all(thermal: thermal);
    final selected = TemplateChoice.selected(settings);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: SegmentedButton<String>(
            key: const ValueKey('bill-paper'),
            segments: [
              ButtonSegment(
                value: BillSettings.paperA4,
                label: Text(
                  l10n.bsPaperA4,
                  key: const ValueKey('bill-paper-a4'),
                ),
              ),
              ButtonSegment(
                value: BillSettings.paperA5,
                label: Text(
                  l10n.bsPaperA5,
                  key: const ValueKey('bill-paper-a5'),
                ),
              ),
              ButtonSegment(
                value: 'thermal',
                label: Text(
                  l10n.bsPaperThermal,
                  key: const ValueKey('bill-paper-thermal'),
                ),
              ),
            ],
            selected: {thermal ? 'thermal' : paper.setting},
            showSelectedIcon: false,
            onSelectionChanged: (value) => _setPaper(value.first),
          ),
        ),
        if (thermal)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              0,
            ),
            child: Row(
              children: [
                Text(
                  l10n.bsRollWidth,
                  style: AppText.caption.copyWith(
                    color: AppColors.secondaryLabelOf(context),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                for (final width in const [
                  BillSettings.paper80mm,
                  BillSettings.paper58mm,
                ]) ...[
                  ChoiceChip(
                    key: ValueKey('bill-paper-$width'),
                    label: Text(width),
                    selected: paper.setting == width,
                    onSelected: (_) =>
                        onChanged(settings.copyWith(paperSize: width)),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: _thumbHeight + 44,
          child: ListView.separated(
            key: const ValueKey('bill-template-gallery'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            itemCount: choices.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.md),
            itemBuilder: (context, index) {
              final choice = choices[index];
              return _TemplateTile(
                key: ValueKey('bill-template-${choice.id}'),
                choice: choice,
                selected: choice.id == selected.id,
                paper: paper,
                themeColor: choice.usesThemeColor ? settings.themeColor : null,
                shop: shop,
                onTap: () => _select(choice, thermal),
              );
            },
          ),
        ),
        if (selected.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xs,
              AppSpacing.lg,
              0,
            ),
            child: Text(
              selected.description,
              style: AppText.caption.copyWith(
                color: AppColors.secondaryLabelOf(context),
              ),
            ),
          ),
      ],
    );
  }
}

class _TemplateTile extends StatelessWidget {
  final TemplateChoice choice;
  final bool selected;
  final InvoicePaper paper;
  final String? themeColor;
  final ShopProfile? shop;
  final VoidCallback onTap;

  const _TemplateTile({
    super.key,
    required this.choice,
    required this.selected,
    required this.paper,
    required this.themeColor,
    required this.shop,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.labelOf(context);
    return Semantics(
      button: true,
      selected: selected,
      label: choice.name,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.smRadius,
        child: SizedBox(
          width: TemplateGallery._tileWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 150),
                height: TemplateGallery._thumbHeight,
                decoration: BoxDecoration(
                  borderRadius: AppRadius.smRadius,
                  border: Border.all(
                    color: selected
                        ? AppColors.accentOf(context)
                        : AppColors.separatorOf(context),
                    width: selected ? 2 : 1,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: AppRadius.smRadius,
                  child: TemplateThumbnail(
                    templateId: choice.id,
                    paper: paper,
                    themeColor: themeColor,
                    shop: shop,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Row(
                children: [
                  if (selected) ...[
                    Icon(
                      Icons.check_circle_rounded,
                      size: 14,
                      color: AppColors.tintOf(context),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                  ],
                  Expanded(
                    child: Text(
                      choice.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.caption.copyWith(
                        color: selected
                            ? ink
                            : AppColors.secondaryLabelOf(context),
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
