import 'package:flutter/material.dart';

class AppColors {
  // Shared UI colors from the Terracotta logo.
  static const terracotta = Color(0xFF8C412B);
  static const logoGold = Color(0xFFFFBE44);
  static const mutedGold = Color(0xFFDC9E40);
  static const awningCream = Color(0xFFFFF5D7);
  static const warmCharcoal = Color(0xFF272523);
  static const warningInk = Color(0xFF765000);

  // Charcoal used by existing dark panels.
  static const navy = Color(0xFF1F1F1F);
  static const navyLight = Color(0xFF2A2A2A);
  static const amber = Color(0xFFF5A623);

  // Text
  static const ink = Color(0xFF2D2520);
  static const inkMuted = Color(0xFF6F645D);
  static const inkFaint = Color(0xFF756B64);

  // Aliases kept for backward compat
  static const textDark = ink;
  static const textMuted = inkMuted;
  static const cream = bg;
  static const creamDark = Color(0xFFEDE4DA);

  // Surfaces
  static const bg = Color(0xFFFAF7F3);
  static const surface = Color(0xFFFFFFFF);

  // Borders
  static const border = Color(0xFFEDE4DA);
  static const borderStrong = Color(0xFFD8C8BB);

  // Status
  static const success = Color(0xFF16A34A);
  static const error = Color(0xFFEF4444);
  static const warning = amber;

  // Dark surfaces use warm neutrals from the logo background.
  static const darkBg = Color(0xFF211F1D);
  static const darkSurface = warmCharcoal;
  static const darkSurfaceRaised = Color(0xFF322D2A);
  static const darkInput = Color(0xFF302B28);
  static const darkInk = Color(0xFFF5EDE4);
  static const darkInkMuted = Color(0xFFBEB0A5);
  static const darkInkFaint = Color(0xFFA99A90);
  static const darkBorder = Color(0xFF403832);
  static const darkBorderStrong = Color(0xFF51463F);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color bgOf(BuildContext context) => isDark(context) ? darkBg : bg;
  static Color surfaceOf(BuildContext context) =>
      isDark(context) ? darkSurface : surface;
  static Color raisedSurfaceOf(BuildContext context) =>
      isDark(context) ? darkSurfaceRaised : surface;
  static Color inkOf(BuildContext context) => isDark(context) ? darkInk : ink;
  static Color inkMutedOf(BuildContext context) =>
      isDark(context) ? darkInkMuted : inkMuted;
  static Color inkFaintOf(BuildContext context) =>
      isDark(context) ? darkInkFaint : inkFaint;
  static Color borderOf(BuildContext context) =>
      isDark(context) ? darkBorder : border;
  static Color borderStrongOf(BuildContext context) =>
      isDark(context) ? darkBorderStrong : borderStrong;
  static Color brandOf(BuildContext context) =>
      isDark(context) ? mutedGold : terracotta;
  static Color softBgOf(BuildContext context) =>
      isDark(context) ? darkSurfaceRaised : bg;
}
