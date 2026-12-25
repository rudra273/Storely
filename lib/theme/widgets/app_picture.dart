import 'package:flutter/material.dart';

import '../app_colors.dart';

/// The 3D shop pictures on Home and More (sources: UI/image-style).
enum AppPictures {
  bills('bills', scale: 0.95),
  addItem('add-item'),
  purchases('purchases', scale: 1.07),
  expenses('expenses', scale: 0.94, hasDark: true),
  dayBook('day-book', scale: 0.91),
  reports('reports', scale: 1.05, hasDark: true),
  labels('labels', scale: 1.13),
  whatsapp('whatsapp', hasDark: true),
  website('website', scale: 0.92, hasDark: true),
  staff('staff', hasDark: true),
  web('web', hasDark: true),
  referral('referral', scale: 0.95, hasDark: true),
  calculator('calculator', scale: 0.95, hasDark: true);

  final String file;

  /// The pictures fill their squares differently; this makes them look the
  /// same size side by side.
  final double scale;

  /// Has a lighter copy, because its dark parts vanish on a dark surface.
  final bool hasDark;

  const AppPictures(this.file, {this.scale = 1, this.hasDark = false});
}

/// One 3D picture. Decorative: hidden from screen readers.
class AppPicture extends StatelessWidget {
  final AppPictures picture;
  final double size;

  const AppPicture(this.picture, {super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    final dark = picture.hasDark && AppColors.isDark(context) ? 'dark/' : '';
    return Transform.scale(
      scale: picture.scale,
      child: Image.asset(
        'assets/pictures/icons/$dark${picture.file}.webp',
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        excludeFromSemantics: true,
      ),
    );
  }
}
