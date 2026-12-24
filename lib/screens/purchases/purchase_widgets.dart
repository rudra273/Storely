import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../models/purchase_bill.dart';
import '../../models/purchase_document.dart';
import '../../theme/app_theme.dart';

/// "24 Dec 2026".
String purchaseDay(DateTime date) => DateFormat('d MMM yyyy').format(date);

/// [purchaseDay] of a stored date, or the text itself when it is not a date.
String purchaseDayText(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : purchaseDay(date);
}

/// "-₹5.00" and "₹5.00" from paise.
String purchasePaiseMoney(BigInt paise) =>
    '${paise.isNegative ? '-' : ''}${purchaseMoney(purchaseCentsText(paise.abs()))}';

/// What the list and the details say about a purchase's payment.
({String label, PillVariant variant}) purchasePaymentStatus(
  PurchaseDocument purchase, {
  DateTime? today,
}) {
  if (purchase.isReversed) {
    return (label: 'Reversed', variant: PillVariant.neutral);
  }
  final late = purchaseDaysLate(purchase, today: today);
  if (late > 0) {
    return (
      label: 'Overdue $late ${late == 1 ? 'day' : 'days'}',
      variant: PillVariant.unpaid,
    );
  }
  return switch (purchase.paymentStatus) {
    'paid' => (label: 'Paid', variant: PillVariant.paid),
    'partial' => (label: 'Part paid', variant: PillVariant.warning),
    'unpaid' => (label: 'Unpaid', variant: PillVariant.unpaid),
    _ => (label: 'Payment not noted', variant: PillVariant.neutral),
  };
}

/// Whole days past the due date while money is still owed, or 0.
int purchaseDaysLate(PurchaseDocument purchase, {DateTime? today}) {
  final due = DateTime.tryParse(purchase.dueDate ?? '');
  if (due == null || purchase.isReversed || !purchase.hasBalanceDue) return 0;
  final now = today ?? DateTime.now();
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(due.year, due.month, due.day)).inDays;
  return days > 0 ? days : 0;
}

/// Paise of a purchase's bill total and of what is still owed on it.
BigInt purchaseTotalPaise(PurchaseDocument purchase) =>
    purchasePaise(purchase.total ?? purchase.subtotal);
BigInt purchaseOwedPaise(PurchaseDocument purchase) =>
    purchase.isReversed ? BigInt.zero : purchasePaise(purchase.balanceDue);

/// A supplier's initial on their own colour, or a truck when none is chosen.
class SupplierAvatar extends StatelessWidget {
  final String? name;
  const SupplierAvatar({super.key, required this.name});

  @override
  Widget build(BuildContext context) {
    final text = name?.trim() ?? '';
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 20,
        backgroundColor: text.isEmpty
            ? AppColors.iconSurfaceOf(context)
            : AppColors.avatarTintOf(context, text),
        child: text.isEmpty
            ? Icon(
                Icons.local_shipping_outlined,
                size: 20,
                color: AppColors.iconGlyphOf(context),
              )
            : Text(
                text.characters.first.toUpperCase(),
                textScaler: TextScaler.noScaling,
                style: AppText.headline.copyWith(
                  color: AppColors.labelOf(context),
                ),
              ),
      ),
    );
  }
}

/// The tear line between the parts of a paper bill.
class BillTearLine extends StatelessWidget {
  const BillTearLine({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    width: double.infinity,
    child: CustomPaint(painter: _TearLinePainter(AppColors.ink300Of(context))),
  );
}

class _TearLinePainter extends CustomPainter {
  final Color color;
  const _TearLinePainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const dash = AppSpacing.xs;
    for (var x = AppSpacing.lg; x < size.width - AppSpacing.lg; x += dash * 2) {
      canvas.drawLine(Offset(x, .5), Offset(x + dash, .5), paint);
    }
  }

  @override
  bool shouldRepaint(_TearLinePainter old) => old.color != color;
}

/// A label with its amount lined up at the end, like the foot of a bill. With
/// [onTap] the row can be edited.
class BillAmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool strong;
  final Color? color;
  final VoidCallback? onTap;

  const BillAmountRow({
    super.key,
    required this.label,
    required this.value,
    this.strong = false,
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final style = strong ? AppText.title3 : AppText.body;
    final ink = color ?? AppColors.labelOf(context);
    final name = Text(
      label,
      style: style.copyWith(
        color: strong ? ink : AppColors.secondaryLabelOf(context),
      ),
    );
    final amount = Text(
      value,
      style: style.copyWith(color: ink, fontFeatures: AppText.tabular),
    );
    final row = Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      // Large text drops the amount to its own line when both do not fit.
      child: AppText.isLarge(context)
          ? Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              children: [name, amount],
            )
          : Row(
              children: [
                Expanded(child: name),
                const SizedBox(width: AppSpacing.sm),
                amount,
              ],
            ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.minTouch),
        child: Center(child: row),
      ),
    );
  }
}
