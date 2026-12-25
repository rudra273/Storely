import 'package:flutter/material.dart';

import '../../db/database_helper.dart';
import '../../l10n/l10n.dart';
import '../../models/bill.dart';
import '../../models/invoice_options.dart';
import '../../services/bill_share.dart';
import '../../theme/app_theme.dart';
import '../../utils/test_keys.dart';

/// What can be done to a saved bill, shared by the bill list and the page
/// shown after creating one.

/// Asks for a reason and cancels [bill]. Returns true when it was cancelled.
Future<bool> cancelBillWithReason(BuildContext context, Bill bill) async {
  if (bill.id == null) return false;
  final reason = await showDialog<String>(
    context: context,
    builder: (_) => _CancelBillDialog(billLabel: billDisplayId(bill)),
  );
  if (reason == null || !context.mounted) return false;
  try {
    await DatabaseHelper.instance.cancelBill(
      bill.id!,
      reason: reason.trim().isEmpty ? context.l10n.correctionRequired : reason,
    );
    return true;
  } catch (error) {
    if (context.mounted) showBillActionError(context, error);
    return false;
  }
}

/// Edits the buyer details and notes; items and amounts stay as billed.
/// Returns true when something was saved.
Future<bool> editBillDetails(BuildContext context, Bill bill) async {
  if (bill.id == null) return false;
  try {
    final changes = await showModalBottomSheet<_BillBuyerDetails>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditBuyerDetailsSheet(bill: bill),
    );
    if (changes == null || !context.mounted) return false;
    await DatabaseHelper.instance.updateBillCustomerDetails(
      bill.id!,
      customerName: changes.customerName,
      customerPhone: changes.customerPhone,
      customerGstin: changes.customerGstin,
      customerGstLegalName: changes.customerGstLegalName,
      customerGstTradeName: changes.customerGstTradeName,
      customerAddressSnapshot: changes.customerAddressSnapshot,
      placeOfSupplyStateCode: changes.placeOfSupplyStateCode,
      notes: changes.notes,
      isB2b: bill.billType == Bill.typeB2b,
    );
    if (!context.mounted) return true;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.buyerDetailsUpdated),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return true;
  } catch (error) {
    if (!context.mounted) return false;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(friendlyError(error))));
    return false;
  }
}

/// Opens WhatsApp with the bill's PDF, in [options]' design when given.
Future<void> sendBillOnWhatsApp(
  BuildContext context,
  Bill bill, {
  InvoiceOptions? options,
}) async {
  var opened = false;
  try {
    opened = await BillShare.sharePdfOnWhatsApp(bill, options: options);
  } catch (error) {
    debugPrint('WhatsApp share failed: $error');
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.whatsappOpenFailed)));
  }
}

void showBillActionError(BuildContext context, Object error) {
  debugPrint('Bill action failed: $error');
  final message = switch (error) {
    ArgumentError(:final message) => '$message',
    StateError(:final message) => message,
    _ => context.l10n.actionFailed,
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

String billDisplayId(Bill bill) {
  if (bill.billNumber.isEmpty) return 'Bill #${bill.id}';
  return bill.billNumber.replaceFirst(RegExp(r'^SHOP-LOCAL-local-'), 'INV-');
}

bool isWalkInName(String name) => switch (name.trim().toLowerCase()) {
  '' || 'walk-in' || 'walk-in customer' => true,
  _ => false,
};

class _CancelBillDialog extends StatefulWidget {
  final String billLabel;

  const _CancelBillDialog({required this.billLabel});

  @override
  State<_CancelBillDialog> createState() => _CancelBillDialogState();
}

class _CancelBillDialogState extends State<_CancelBillDialog> {
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      icon: Icon(
        Icons.block_rounded,
        color: AppColors.dangerOf(context),
        size: 32,
      ),
      title: Text(l10n.cancelBill),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.cancelBillQuestion(widget.billLabel)),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _reasonCtrl,
            textCapitalization: TextCapitalization.sentences,
            minLines: 2,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: l10n.cancelReasonLabel,
              prefixIcon: const Icon(Icons.notes_outlined),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.keepBill),
        ),
        TestKeys.tag(
          TestKeys.confirmBtn,
          FilledButton(
            onPressed: () => Navigator.pop(context, _reasonCtrl.text),
            style: StorelyTheme.destructiveButton(context),
            child: Text(l10n.cancelBill),
          ),
          button: true,
        ),
      ],
    );
  }
}

typedef _BillBuyerDetails = ({
  String customerName,
  String customerPhone,
  String customerGstin,
  String customerGstLegalName,
  String customerGstTradeName,
  String customerAddressSnapshot,
  String placeOfSupplyStateCode,
  String notes,
});

class _EditBuyerDetailsSheet extends StatefulWidget {
  final Bill bill;

  const _EditBuyerDetailsSheet({required this.bill});

  @override
  State<_EditBuyerDetailsSheet> createState() => _EditBuyerDetailsSheetState();
}

class _EditBuyerDetailsSheetState extends State<_EditBuyerDetailsSheet> {
  Bill get bill => widget.bill;
  late final nameCtrl = TextEditingController(
    text: isWalkInName(bill.customerName) ? '' : bill.customerName,
  );
  late final phoneCtrl = TextEditingController(text: bill.customerPhone);
  late final gstinCtrl = TextEditingController(text: bill.customerGstin);
  late final legalNameCtrl = TextEditingController(
    text: bill.customerGstLegalName,
  );
  late final tradeNameCtrl = TextEditingController(
    text: bill.customerGstTradeName,
  );
  late final addressCtrl = TextEditingController(
    text: bill.customerAddressSnapshot,
  );
  late final stateCodeCtrl = TextEditingController(
    text: bill.placeOfSupplyStateCode,
  );
  late final notesCtrl = TextEditingController(text: bill.notes);

  @override
  void dispose() {
    nameCtrl.dispose();
    phoneCtrl.dispose();
    gstinCtrl.dispose();
    legalNameCtrl.dispose();
    tradeNameCtrl.dispose();
    addressCtrl.dispose();
    stateCodeCtrl.dispose();
    notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final _BillBuyerDetails changes = (
      customerName: nameCtrl.text,
      customerPhone: phoneCtrl.text,
      customerGstin: gstinCtrl.text,
      customerGstLegalName: legalNameCtrl.text,
      customerGstTradeName: tradeNameCtrl.text,
      customerAddressSnapshot: addressCtrl.text,
      placeOfSupplyStateCode: stateCodeCtrl.text,
      notes: notesCtrl.text,
    );
    Navigator.pop(context, changes);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevatedOf(context),
            borderRadius: AppRadius.xlRadius,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.separatorOf(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(l10n.editBuyerDetails, style: AppText.title3),
                const SizedBox(height: 4),
                Text(l10n.editBuyerDetailsHint, style: AppText.caption),
                const SizedBox(height: AppSpacing.lg),
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: l10n.customerName,
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: l10n.bsCustomerPhone,
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                if (bill.billType == Bill.typeB2b) ...[
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: gstinCtrl,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                      labelText: l10n.customerGstin,
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: legalNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l10n.legalName,
                      prefixIcon: const Icon(Icons.business_center_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: tradeNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: l10n.bsTradeName,
                      prefixIcon: const Icon(Icons.storefront_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: addressCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: l10n.businessAddress,
                      prefixIcon: const Icon(Icons.location_on_outlined),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextField(
                    controller: stateCodeCtrl,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: l10n.placeOfSupplyCode,
                      prefixIcon: const Icon(Icons.map_outlined),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                TextField(
                  key: const ValueKey('edit-bill-notes'),
                  controller: notesCtrl,
                  maxLength: 500,
                  minLines: 1,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: l10n.billNotesOptional,
                    prefixIcon: const Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l10n.cancel),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: FilledButton(
                        onPressed: _save,
                        child: Text(l10n.save),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
