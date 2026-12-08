import 'package:flutter/material.dart';

/// Production mobile business typography scale: compact enough for scannable
/// billing/inventory lists while scaling cleanly up to 200 % system text.
/// Weights stay in 400–700. Colours are applied from theme/semantic tokens.
class AppText {
  static const largeTitle = TextStyle(
    fontSize: 26,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    height: 32 / 26,
  );

  static const title1 = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
    height: 34 / 28,
  );

  static const title2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
    height: 26 / 20,
  );

  static const title3 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    height: 22 / 17,
  );

  static const headline = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.1,
    height: 20 / 15,
  );

  static const body = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
  );

  static const callout = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 19 / 14,
  );

  static const subheadline = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    height: 18 / 13,
  );

  static const footnote = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
  );

  static const caption1 = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w500,
    height: 15 / 11.5,
  );

  /// Status pills and compact badges only.
  static const caption2 = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    height: 14 / 11,
  );

  /// True when the phone's text size is 130 % or more. Rows then stack
  /// their trailing value under the title and drop optional labels.
  static bool isLarge(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(body.fontSize!) >=
      body.fontSize! * 1.3;

  /// Money: tabular figures so amounts line up cleanly in columns.
  static const tabular = [FontFeature.tabularFigures()];

  // Semantic aliases mapped onto the crisp scale above.
  static const display = title1;
  static const title = title3;
  static const subtitle = headline;
  static const label = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
    height: 16 / 12.5,
  );
  static const caption = footnote;

  static TextTheme get textTheme => const TextTheme(
    titleLarge: title3,
    titleMedium: headline,
    titleSmall: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 19 / 14,
    ),
    bodyLarge: body,
    bodyMedium: body,
    bodySmall: footnote,
    labelLarge: TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      height: 19 / 14,
    ),
    labelMedium: label,
    labelSmall: caption1,
  );
}
