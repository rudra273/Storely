import 'package:flutter/material.dart';

/// Text styles on Apple's type scale (docs/ui-redesign-plan.md section 4).
/// Weights are 400–700 only. Colours come from the theme.
class AppText {
  static const largeTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 41 / 34,
  );

  static const title1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    height: 34 / 28,
  );

  static const title2 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    height: 28 / 22,
  );

  static const title3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 25 / 20,
  );

  static const headline = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 22 / 17,
  );

  static const body = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w400,
    height: 22 / 17,
  );

  static const callout = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 21 / 16,
  );

  static const subheadline = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 20 / 15,
  );

  static const footnote = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
  );

  static const caption1 = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
  );

  /// Pills only; never smaller.
  static const caption2 = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w500,
    height: 13 / 11,
  );

  /// True when the phone's text size is 130 % or more. Rows then stack
  /// their trailing value under the title and drop optional labels
  /// (docs/ui-redesign-plan.md section 4).
  static bool isLarge(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(body.fontSize!) >=
      body.fontSize! * 1.3;

  /// Money: tabular figures so amounts line up in columns.
  static const tabular = [FontFeature.tabularFigures()];

  // Legacy names, mapped onto the scale above.
  static const display = title1;
  static const title = title3;
  static const subtitle = headline;
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 18 / 13,
  );
  static const caption = footnote;

  // Display and headline roles keep Material's sizes: only system pickers
  // use them, and our screens use the styles above directly.
  static TextTheme get textTheme => const TextTheme(
    titleLarge: title3,
    titleMedium: headline,
    titleSmall: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      height: 20 / 15,
    ),
    bodyLarge: body,
    bodyMedium: subheadline,
    bodySmall: footnote,
    labelLarge: headline,
    labelMedium: label,
    labelSmall: caption1,
  );
}
