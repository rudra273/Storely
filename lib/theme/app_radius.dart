import 'package:flutter/material.dart';

/// Radii: sm 8 (pills, small tiles), md 12 (inputs, buttons),
/// lg 16 (cards, grouped lists), xl 24 (sheets).
class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;

  static final smRadius = BorderRadius.circular(sm);
  static final mdRadius = BorderRadius.circular(md);
  static final lgRadius = BorderRadius.circular(lg);
  static final xlRadius = BorderRadius.circular(xl);
  static final pillRadius = BorderRadius.circular(pill);
}
