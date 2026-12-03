part of '../bills_screen.dart';

class _AmountRow extends StatelessWidget {
  final String label;
  final String value;
  const _AmountRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppText.caption)),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppText.caption.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final VoidCallback onPressed;
  final IconData icon;
  final String label;
  final Color color;

  const _ActionButton({
    required this.onPressed,
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: 0.5,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 17),
        label: Text(label, overflow: TextOverflow.ellipsis),
        style: TextButton.styleFrom(
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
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
    text: _isWalkIn(bill.customerName) ? '' : bill.customerName,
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
            color: AppColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(24),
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
                      color: AppColors.borderStrongOf(context),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.editBuyerDetails,
                  style: AppText.title.copyWith(fontSize: 18),
                ),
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

class _PaymentChip extends StatelessWidget {
  final String status;
  const _PaymentChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final isPaid = status == Bill.statusPaid;
    final isPartial = status == Bill.statusPartial;
    return StatusPill(
      label: switch (status) {
        Bill.statusPaid => context.l10n.paid,
        Bill.statusPartial => context.l10n.partial,
        _ => context.l10n.unpaid,
      },
      variant: isPaid
          ? PillVariant.paid
          : isPartial
          ? PillVariant.warning
          : PillVariant.unpaid,
    );
  }
}
