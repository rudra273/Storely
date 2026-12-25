import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';
import '../../theme/app_theme.dart';

/// Expense categories are saved in English; only what is shown is translated.
/// A name this app does not know is shown as it is.
String expenseCategoryLabel(BuildContext context, String category) {
  final l10n = context.l10n;
  return switch (category) {
    'Rent' => l10n.expCatRent,
    'Salary' => l10n.expCatSalary,
    'Electricity' => l10n.expCatElectricity,
    'Transport' => l10n.expCatTransport,
    'Tea & snacks' => l10n.expCatTea,
    'Repairs' => l10n.expCatRepairs,
    'Phone & internet' => l10n.expCatPhone,
    'Other' => l10n.expCatOther,
    _ => category,
  };
}

String expenseMethodLabel(BuildContext context, String method) =>
    switch (method) {
      'upi' => context.l10n.paymentUpi,
      'card' => context.l10n.cardPayment,
      'bank' => context.l10n.expBank,
      _ => context.l10n.cash,
    };

/// Each category keeps one icon and colour on the tiles, rows and form.
({IconData icon, Color glyph, Color soft}) expenseCategoryLook(
  BuildContext context,
  String category,
) {
  final (icon, color) = switch (category) {
    'Rent' => (Icons.home_work_outlined, AppColors.toolBlue),
    'Salary' => (Icons.badge_outlined, AppColors.toolGreen),
    'Electricity' => (Icons.bolt_outlined, AppColors.brandGold),
    'Transport' => (Icons.local_shipping_outlined, AppColors.toolOrange),
    'Tea & snacks' => (Icons.local_cafe_outlined, AppColors.toolTeal),
    'Repairs' => (Icons.build_outlined, AppColors.toolViolet),
    'Phone & internet' => (Icons.smartphone_outlined, AppColors.toolPink),
    _ => (Icons.receipt_long_outlined, AppColors.ink500),
  };
  final dark = AppColors.isDark(context);
  return (
    icon: icon,
    // Darker than the tint in light mode, lighter in dark mode.
    glyph: Color.lerp(
      color,
      dark ? AppColors.labelDark : AppColors.label,
      dark ? .3 : .35,
    )!,
    soft: Color.alphaBlend(
      color.withValues(alpha: dark ? .2 : .16),
      AppColors.surfaceOf(context),
    ),
  );
}

class ExpenseCategoryIcon extends StatelessWidget {
  static const size = 40.0;

  final String category;
  const ExpenseCategoryIcon(this.category, {super.key});

  @override
  Widget build(BuildContext context) {
    final look = expenseCategoryLook(context, category);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: look.soft,
          borderRadius: AppRadius.mdRadius,
        ),
        child: Icon(look.icon, size: 22, color: look.glyph),
      ),
    );
  }
}
