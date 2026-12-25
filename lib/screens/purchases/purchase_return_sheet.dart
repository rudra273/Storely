import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../models/purchase_bill.dart';
import '../../models/purchase_document.dart';
import '../../services/cloud_service.dart';
import '../../theme/app_theme.dart';
import '../../utils/decimal_text.dart';
import 'purchase_widgets.dart';

/// What the server says a return comes to, for `purchase` and the goods typed.
typedef PurchaseReturnPreviewer =
    Future<Map<String, dynamic>> Function(
      String purchaseUuid,
      Map<String, Object?> payload,
    );

/// Asks what goes back to the supplier. Pops the return to save, without its
/// request key. Every figure comes from the server's preview.
class PurchaseReturnSheet extends StatefulWidget {
  final PurchaseDocument purchase;
  final PurchaseReturnPreviewer? preview;

  const PurchaseReturnSheet({super.key, required this.purchase, this.preview});

  @override
  State<PurchaseReturnSheet> createState() => _PurchaseReturnSheetState();
}

class _PurchaseReturnSheetState extends State<PurchaseReturnSheet> {
  static const _wait = Duration(milliseconds: 400);

  late final List<PurchaseDocumentItem> _items = [
    for (final item in widget.purchase.lineItems)
      if (item.hasReturnableQuantity) item,
  ];
  late final Map<String, TextEditingController> _quantities = {
    for (final item in _items) item.uuid: TextEditingController(),
  };
  final _reason = TextEditingController();
  final _tax = TextEditingController();
  String _refundMethod = 'cash';
  String? _error;

  Timer? _timer;

  /// Raised on every change, so a late reply for older input is dropped.
  int _asked = 0;
  bool _loading = false;
  Map<String, dynamic>? _preview;
  String? _previewError;

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in _quantities.values) {
      controller.dispose();
    }
    _reason.dispose();
    _tax.dispose();
    super.dispose();
  }

  BigInt _paise(String key) => purchasePaise(_preview?[key]?.toString());

  /// The goods and GST typed so far, or what is wrong with them.
  ({Map<String, Object?>? payload, String? error}) _read() {
    final l10n = context.l10n;
    final lines = <Map<String, Object?>>[];
    for (final item in _items) {
      final raw = _quantities[item.uuid]!.text.trim();
      if (raw.isEmpty) continue;
      if (!RegExp(r'^\d+(\.\d{1,4})?$').hasMatch(raw)) {
        return (payload: null, error: l10n.purBadQty(item.productName));
      }
      final quantity = decimalScaledInteger(raw, scale: 4);
      if (quantity == BigInt.zero) continue;
      if (quantity > decimalScaledInteger(item.returnableQuantity, scale: 4)) {
        return (
          payload: null,
          error: l10n.purQtyOver(item.productName, item.returnableQuantity),
        );
      }
      lines.add({
        'purchase_item_uuid': item.uuid,
        'quantity': normalizePurchaseDecimal(raw),
      });
    }
    if (lines.isEmpty) return (payload: null, error: l10n.purReturnNone);
    final tax = _tax.text.trim();
    if (tax.isNotEmpty && !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(tax)) {
      return (payload: null, error: l10n.purBadTax);
    }
    return (
      payload: {
        'return_date': DateTime.now().toIso8601String().substring(0, 10),
        // Left out, the server takes it from the purchase.
        if (tax.isNotEmpty) 'tax_amount': tax,
        'items': lines,
      },
      error: null,
    );
  }

  void _changed({Duration wait = _wait}) {
    _timer?.cancel();
    final asked = ++_asked;
    final payload = _read().payload;
    setState(() {
      _error = null;
      _preview = null;
      _previewError = null;
      _loading = payload != null;
    });
    if (payload == null) return;
    _timer = Timer(wait, () => unawaited(_load(asked, payload)));
  }

  Future<void> _load(int asked, Map<String, Object?> payload) async {
    final ask = widget.preview ?? CloudService.instance.previewPurchaseReturn;
    try {
      final preview = await ask(widget.purchase.uuid, payload);
      if (!mounted || asked != _asked) return;
      setState(() {
        _preview = preview;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || asked != _asked) return;
      setState(() {
        _previewError = purchaseErrorText(context, error);
        _loading = false;
      });
    }
  }

  void _save() {
    final reason = _reason.text.trim();
    final read = _read();
    final error = reason.length < 3 ? context.l10n.purReasonShort : read.error;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    // Only what the page has shown is saved.
    if (_preview == null) return _changed(wait: Duration.zero);
    Navigator.of(context).pop(<String, Object?>{
      ...read.payload!,
      'reason': reason,
      'refund_method': _paise('refund_amount') > BigInt.zero
          ? _refundMethod
          : null,
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final danger = TextStyle(color: AppColors.dangerOf(context));
    const number = TextInputType.numberWithOptions(decimal: true);
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.purReturnTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final item in _items) ...[
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.productName,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        Text(
                          l10n.purReturnable(
                            '${item.returnableQuantity} ${item.unitName ?? ''}'
                                .trim(),
                            purchaseMoney(item.unitCost),
                          ),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      key: ValueKey('return-qty-${item.uuid}'),
                      controller: _quantities[item.uuid],
                      keyboardType: number,
                      decoration: InputDecoration(
                        labelText: l10n.purReturnQty,
                        isDense: true,
                      ),
                      onChanged: (_) => _changed(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
            TextField(
              key: const ValueKey('return-reason'),
              controller: _reason,
              decoration: InputDecoration(labelText: l10n.purReason),
            ),
            TextField(
              key: const ValueKey('return-tax'),
              controller: _tax,
              keyboardType: number,
              decoration: InputDecoration(
                labelText: l10n.purTaxCredit,
                helperText: l10n.purReturnGstAuto,
                helperMaxLines: 3,
              ),
              onChanged: (_) => _changed(),
            ),
            const SizedBox(height: AppSpacing.sm),
            if (_loading)
              Row(
                children: [
                  const SizedBox.square(
                    dimension: AppSpacing.lg,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(child: Text(l10n.purReturnWorking)),
                ],
              ),
            if (_previewError != null) ...[
              Text(_previewError!, style: danger),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _changed(wait: Duration.zero),
                  child: Text(l10n.retry),
                ),
              ),
            ],
            if (_preview != null) ..._figures(l10n),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(_error!, style: danger),
            ],
            const SizedBox(height: AppSpacing.md),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: AppSpacing.sm,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                FilledButton(
                  onPressed: _loading ? null : _save,
                  child: Text(l10n.purRecordReturn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _figures(AppLocalizations l10n) {
    final discount = _paise('discount_amount');
    final credit = _paise('payable_credit');
    final refund = _paise('refund_amount');
    return [
      BillAmountRow(
        label: l10n.purReturnItemsValue,
        value: purchasePaiseMoney(_paise('subtotal')),
      ),
      BillAmountRow(
        label: l10n.billGstTaxPreview,
        value: purchasePaiseMoney(_paise('tax_amount')),
      ),
      if (discount != BigInt.zero)
        BillAmountRow(
          label: l10n.purReturnDiscount,
          value: purchasePaiseMoney(-discount),
        ),
      BillAmountRow(
        label: l10n.purReturnTotal,
        value: purchasePaiseMoney(_paise('total')),
        strong: true,
      ),
      if (credit > BigInt.zero)
        BillAmountRow(
          label: l10n.purTakenOff,
          value: purchasePaiseMoney(credit),
        ),
      if (refund > BigInt.zero) ...[
        BillAmountRow(
          label: l10n.purRefundDue,
          value: purchasePaiseMoney(refund),
        ),
        DropdownButtonFormField<String>(
          initialValue: _refundMethod,
          isExpanded: true,
          decoration: InputDecoration(labelText: l10n.purRefundMethod),
          items: [
            for (final method in const [
              'cash',
              'upi',
              'card',
              'bank_transfer',
              'online',
            ])
              DropdownMenuItem(
                value: method,
                child: Text(supplierMethodLabel(context, method)),
              ),
          ],
          onChanged: (v) => setState(() => _refundMethod = v ?? 'cash'),
        ),
      ],
    ];
  }
}
