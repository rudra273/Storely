import 'package:flutter/material.dart';

import '../app_colors.dart';

/// Line drawings for empty and first screens (sources: UI/image-style,
/// build_art.py).
enum AppArts { items, parties, bills, purchases, expenses, done, search, shop }

/// One drawing, 4:3. Decorative: hidden from screen readers.
class AppArt extends StatelessWidget {
  final AppArts art;
  final double width;

  const AppArt(this.art, {super.key, this.width = 176});

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context) ? 'dark/' : '';
    return Image.asset(
      'assets/pictures/art/$dark${art.name}.webp',
      width: width,
      height: width * 3 / 4,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

/// Small two-tone icons for lists and grids (sources: UI/image-style,
/// build_svg.py).
enum AppLineIcons {
  bills('bills'),
  purchases('purchases'),
  expenses('expenses'),
  dayBook('day-book'),
  profit('reports'),
  dues('record-payment'),
  itemSales('item-sales'),
  customerSales('customer-sales'),
  billProfit('bill-profit'),
  supplierDues('supplier-dues'),
  stock('stock'),
  expiring('expiring'),
  tax('tax'),
  gstr('gstr');

  final String file;

  const AppLineIcons(this.file);
}

/// One line icon. Decorative: hidden from screen readers.
class AppLineIcon extends StatelessWidget {
  final AppLineIcons icon;
  final double size;

  const AppLineIcon(this.icon, {super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.isDark(context) ? 'dark/' : '';
    return Image.asset(
      'assets/pictures/line/$dark${icon.file}.webp',
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
