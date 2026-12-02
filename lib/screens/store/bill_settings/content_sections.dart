import 'package:flutter/material.dart';

import '../../../l10n/l10n.dart';
import '../../../models/bill_settings.dart';
import 'settings_rows.dart';

/// Shop details printed at the top, with the logo and signature images.
class BusinessDetailsSection extends StatelessWidget {
  final BillSettings settings;
  final ValueChanged<BillSettings> onChanged;
  final VoidCallback onPickLogo;
  final VoidCallback onPickSignature;

  const BusinessDetailsSection({
    super.key,
    required this.settings,
    required this.onChanged,
    required this.onPickLogo,
    required this.onPickSignature,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = settings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillSettingsHeader(l10n.bsBusinessDetails),
        BillSettingsAssetRow(
          key: const ValueKey('bill-setting-logo'),
          title: l10n.bsShopLogo,
          hasAsset: s.shopLogoBase64 != null,
          enabled: s.showShopLogo,
          onToggle: (v) => onChanged(s.copyWith(showShopLogo: v)),
          onPick: onPickLogo,
          onClear: () => onChanged(s.copyWith(clearShopLogo: true)),
        ),
        BillSettingsSwitch(
          title: l10n.bsShopName,
          value: s.showShopName,
          onChanged: (v) => onChanged(s.copyWith(showShopName: v)),
        ),
        BillSettingsSwitch(
          title: l10n.bsShopAddress,
          value: s.showShopAddress,
          onChanged: (v) => onChanged(s.copyWith(showShopAddress: v)),
        ),
        BillSettingsSwitch(
          title: l10n.bsShopPhone,
          value: s.showShopPhone,
          onChanged: (v) => onChanged(s.copyWith(showShopPhone: v)),
        ),
        BillSettingsSwitch(
          title: l10n.bsShopEmail,
          value: s.showShopEmail,
          onChanged: (v) => onChanged(s.copyWith(showShopEmail: v)),
        ),
        BillSettingsSwitch(
          title: l10n.bsShopGstin,
          value: s.showShopGstin,
          onChanged: (v) => onChanged(s.copyWith(showShopGstin: v)),
        ),
        BillSettingsAssetRow(
          key: const ValueKey('bill-setting-signature'),
          title: l10n.bsSignature,
          hasAsset: s.digitalSignatureBase64 != null,
          enabled: s.showDigitalSignature,
          onToggle: (v) => onChanged(s.copyWith(showDigitalSignature: v)),
          onPick: onPickSignature,
          onClear: () => onChanged(s.copyWith(clearDigitalSignature: true)),
        ),
      ],
    );
  }
}

/// Customer block and the invoice number / date row.
class PartyDetailsSection extends StatelessWidget {
  final BillSettings settings;
  final ValueChanged<BillSettings> onChanged;

  const PartyDetailsSection({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = settings;
    Widget row(String title, bool value, BillSettings Function(bool) apply) =>
        BillSettingsSwitch(
          title: title,
          value: value,
          onChanged: (v) => onChanged(apply(v)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillSettingsHeader(l10n.bsPartyDetails),
        row(
          l10n.bsCustomerName,
          s.showCustomerName,
          (v) => s.copyWith(showCustomerName: v),
        ),
        row(
          l10n.bsCustomerPhone,
          s.showCustomerPhone,
          (v) => s.copyWith(showCustomerPhone: v),
        ),
        row(
          l10n.bsCustomerAddress,
          s.showCustomerAddress,
          (v) => s.copyWith(showCustomerAddress: v),
        ),
        row(
          l10n.bsCustomerGstin,
          s.showCustomerGstin,
          (v) => s.copyWith(showCustomerGstin: v),
        ),
        row(
          l10n.bsLegalName,
          s.showCustomerLegalName,
          (v) => s.copyWith(showCustomerLegalName: v),
        ),
        row(
          l10n.bsTradeName,
          s.showCustomerTradeName,
          (v) => s.copyWith(showCustomerTradeName: v),
        ),
        row(
          l10n.bsCustomerPlaceOfSupply,
          s.showCustomerPlaceOfSupply,
          (v) => s.copyWith(showCustomerPlaceOfSupply: v),
        ),
        BillSettingsHeader(l10n.bsInvoiceInfo),
        row(
          l10n.bsInvoiceNumber,
          s.showInvoiceNumber,
          (v) => s.copyWith(showInvoiceNumber: v),
        ),
        row(
          l10n.bsInvoiceDate,
          s.showInvoiceDate,
          (v) => s.copyWith(showInvoiceDate: v),
        ),
        row(
          l10n.bsInvoicePlaceOfSupply,
          s.showInvoicePlaceOfSupply,
          (v) => s.copyWith(showInvoicePlaceOfSupply: v),
        ),
        row(
          l10n.bsSupplyType,
          s.showInvoiceSupplyType,
          (v) => s.copyWith(showInvoiceSupplyType: v),
        ),
      ],
    );
  }
}

/// Which columns the item table prints.
class ItemColumnsSection extends StatelessWidget {
  final BillSettings settings;
  final ValueChanged<BillSettings> onChanged;

  const ItemColumnsSection({
    super.key,
    required this.settings,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = settings;
    Widget row(String title, bool value, BillSettings Function(bool) apply) =>
        BillSettingsSwitch(
          title: title,
          value: value,
          onChanged: (v) => onChanged(apply(v)),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BillSettingsHeader(l10n.bsItemColumns),
        row(
          l10n.bsColSerial,
          s.showItemSerialColumn,
          (v) => s.copyWith(showItemSerialColumn: v),
        ),
        row(
          l10n.bsColItemName,
          s.showItemNameColumn,
          (v) => s.copyWith(showItemNameColumn: v),
        ),
        row(
          l10n.bsColHsn,
          s.showHsnColumn,
          (v) => s.copyWith(showHsnColumn: v),
        ),
        row(
          l10n.bsColQuantity,
          s.showQuantityColumn,
          (v) => s.copyWith(showQuantityColumn: v),
        ),
        row(
          l10n.bsColRate,
          s.showRateColumn,
          (v) => s.copyWith(showRateColumn: v),
        ),
        row(
          l10n.bsColGstPercent,
          s.showGstPercentColumn,
          (v) => s.copyWith(showGstPercentColumn: v),
        ),
        row(
          l10n.bsColGstAmount,
          s.showGstAmountColumn,
          (v) => s.copyWith(showGstAmountColumn: v),
        ),
        row(
          l10n.bsColAmount,
          s.showAmountColumn,
          (v) => s.copyWith(showAmountColumn: v),
        ),
      ],
    );
  }
}
