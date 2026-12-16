import 'package:flutter/material.dart';

/// Crisp modern radii: sm 8 (chips, icon tiles, pills), md 10 (inputs,
/// buttons, segmented tracks), lg 14 (cards, grouped lists), xl 20 (sheets).
class AppRadius {
  static const double sm = 8;
  static const double md = 10;
  static const double lg = 14;
  static const double xl = 20;
  static const double pill = 999;

  /// Home's yellow summary card and the white panel inside it.
  static const double hero = 24;
  static const double heroInset = 18;

  static final smRadius = BorderRadius.circular(sm);
  static final mdRadius = BorderRadius.circular(md);
  static final lgRadius = BorderRadius.circular(lg);
  static final xlRadius = BorderRadius.circular(xl);
  static final pillRadius = BorderRadius.circular(pill);
  static final heroRadius = BorderRadius.circular(hero);
  static final heroInsetRadius = BorderRadius.circular(heroInset);
}
