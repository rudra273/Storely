import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_spacing.dart';
import 'app_text.dart';

export 'app_colors.dart';
export 'app_spacing.dart';
export 'app_radius.dart';
export 'app_shadows.dart';
export 'app_text.dart';
export 'widgets/app_card.dart';
export 'widgets/compact_list_row.dart';
export 'widgets/section_header.dart';
export 'widgets/status_pill.dart';
export 'widgets/app_screen_header.dart';
export 'widgets/app_info_action.dart';
export 'widgets/app_state_views.dart';

class StorelyTheme {
  /// Filled red button for confirming a delete or discard. White text on
  /// red in light mode, black on the brighter red in dark mode.
  static ButtonStyle destructiveButton(BuildContext context) =>
      FilledButton.styleFrom(
        backgroundColor: AppColors.dangerOf(context),
        foregroundColor: AppColors.isDark(context)
            ? Colors.black
            : Colors.white,
      );

  static ThemeData light() => _build(
    brightness: Brightness.light,
    bg: AppColors.background,
    surface: AppColors.surface,
    raisedSurface: AppColors.surface,
    fill: AppColors.fill,
    softFill: AppColors.softFill,
    ink: AppColors.label,
    inkMuted: AppColors.secondaryLabel,
    border: AppColors.cardBorder,
    separator: AppColors.separator,
    accent: AppColors.accent,
    onAccent: AppColors.onAccent,
    accentSoft: AppColors.accentSoft,
    onAccentSoft: AppColors.onAccentSoft,
    tint: AppColors.tint,
    danger: AppColors.dangerLight,
  );

  static ThemeData dark() => _build(
    brightness: Brightness.dark,
    bg: AppColors.backgroundDark,
    surface: AppColors.surfaceDarkBase,
    raisedSurface: AppColors.surfaceElevatedDark,
    fill: AppColors.fillDark,
    softFill: AppColors.surfaceElevatedDark,
    ink: AppColors.labelDark,
    inkMuted: AppColors.secondaryLabelDark,
    border: AppColors.cardBorderDark,
    separator: AppColors.separatorDark,
    accent: AppColors.accentDark,
    onAccent: AppColors.onAccentDark,
    accentSoft: AppColors.accentSoftDark,
    onAccentSoft: AppColors.onAccentSoftDark,
    tint: AppColors.tintDark,
    danger: AppColors.dangerDark,
  );

  static ThemeData _build({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color raisedSurface,
    required Color fill,
    required Color softFill,
    required Color ink,
    required Color inkMuted,
    required Color border,
    required Color separator,
    required Color accent,
    required Color onAccent,
    required Color accentSoft,
    required Color onAccentSoft,
    required Color tint,
    required Color danger,
  }) {
    final isDark = brightness == Brightness.dark;
    final baseTextTheme = AppText.textTheme.apply(
      bodyColor: ink,
      displayColor: ink,
      decorationColor: ink,
    );
    WidgetStateProperty<Color?> selected(Color on, [Color? off]) =>
        WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? on : off,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      cardColor: surface,
      dividerColor: separator,
      textTheme: baseTextTheme,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _ReducedMotionTransitions(
            PredictiveBackPageTransitionsBuilder(),
          ),
        },
      ),
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: accent,
        onPrimary: onAccent,
        primaryContainer: accentSoft,
        onPrimaryContainer: onAccentSoft,
        secondary: accent,
        onSecondary: onAccent,
        secondaryContainer: accentSoft,
        onSecondaryContainer: onAccentSoft,
        tertiary: tint,
        onTertiary: isDark ? Colors.black : Colors.white,
        tertiaryContainer: accentSoft,
        onTertiaryContainer: onAccentSoft,
        error: danger,
        onError: isDark ? Colors.black : Colors.white,
        surface: surface,
        onSurface: ink,
        surfaceTint: Colors.transparent,
        surfaceContainerLowest: surface,
        surfaceContainerLow: surface,
        surfaceContainer: raisedSurface,
        surfaceContainerHigh: raisedSurface,
        surfaceContainerHighest: fill,
        onSurfaceVariant: inkMuted,
        outline: separator,
        outlineVariant: border,
        inverseSurface: isDark ? AppColors.labelDark : AppColors.label,
        onInverseSurface: isDark ? AppColors.label : AppColors.labelDark,
        inversePrimary: isDark ? AppColors.accent : AppColors.accentDark,
      ),
      appBarTheme: AppBarTheme(
        centerTitle: false,
        backgroundColor: bg,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        shadowColor: separator,
        iconTheme: IconThemeData(color: ink),
        actionsIconTheme: IconThemeData(color: ink),
        titleTextStyle: AppText.title3.copyWith(
          color: ink,
          fontWeight: FontWeight.w700,
        ),
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
              )
            : SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
              ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: raisedSurface,
        selectedItemColor: tint,
        unselectedItemColor: inkMuted,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: raisedSurface,
        indicatorColor: accentSoft,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: raisedSurface,
        modalBackgroundColor: raisedSurface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: false,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lgRadius,
          side: BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: fill,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.mdRadius,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdRadius,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdRadius,
          borderSide: BorderSide(color: accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdRadius,
          borderSide: BorderSide(color: danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: AppRadius.mdRadius,
          borderSide: BorderSide(color: danger, width: 2),
        ),
        hintStyle: AppText.body.copyWith(color: inkMuted),
        labelStyle: AppText.subheadline.copyWith(color: inkMuted),
        floatingLabelStyle: AppText.subheadline.copyWith(color: ink),
        errorStyle: AppText.footnote.copyWith(color: danger),
        prefixIconColor: inkMuted,
        suffixIconColor: inkMuted,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: tint,
        selectionColor: accent.withValues(alpha: 0.4),
        selectionHandleColor: accent,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          disabledBackgroundColor: fill,
          disabledForegroundColor: inkMuted,
          minimumSize: const Size(64, AppSpacing.minTouch),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdRadius),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: AppText.headline,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          minimumSize: const Size(64, AppSpacing.minTouch),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdRadius),
          textStyle: AppText.headline,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          side: BorderSide(color: separator),
          minimumSize: const Size(64, AppSpacing.minTouch),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.mdRadius),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          textStyle: AppText.headline,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tint,
          minimumSize: const Size(48, AppSpacing.minTouch),
          textStyle: AppText.subheadline.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(AppSpacing.minTouch, AppSpacing.minTouch),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accent,
        foregroundColor: onAccent,
        elevation: 2,
      ),
      dividerTheme: DividerThemeData(
        color: separator,
        thickness: 0.5,
        space: 1,
      ),
      dataTableTheme: DataTableThemeData(
        headingTextStyle: AppText.footnote.copyWith(
          color: inkMuted,
          fontWeight: FontWeight.w600,
        ),
        dataTextStyle: AppText.subheadline.copyWith(color: ink),
        headingRowColor: WidgetStatePropertyAll(softFill),
        dataRowColor: WidgetStatePropertyAll(surface),
        dividerThickness: 0.5,
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        menuStyle: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(raisedSurface),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
        textStyle: AppText.body.copyWith(color: ink),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: raisedSurface,
        surfaceTintColor: Colors.transparent,
        textStyle: AppText.body.copyWith(color: ink),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdRadius),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: fill,
          foregroundColor: inkMuted,
          selectedBackgroundColor: accentSoft,
          selectedForegroundColor: onAccentSoft,
          side: BorderSide(color: fill),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: fill,
        selectedColor: accentSoft,
        checkmarkColor: onAccentSoft,
        labelStyle: AppText.subheadline.copyWith(color: ink),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.smRadius),
        side: BorderSide.none,
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: ink,
        unselectedLabelColor: inkMuted,
        indicatorColor: accent,
        dividerColor: separator,
        labelStyle: AppText.subheadline.copyWith(fontWeight: FontWeight.w600),
        unselectedLabelStyle: AppText.subheadline,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: selected(onAccent),
        trackColor: selected(accent),
        trackOutlineColor: selected(accent),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: selected(accent),
        checkColor: WidgetStatePropertyAll(onAccent),
        side: BorderSide(color: inkMuted, width: 1.5),
      ),
      radioTheme: RadioThemeData(fillColor: selected(tint, inkMuted)),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: fill,
        circularTrackColor: Colors.transparent,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: accent,
        thumbColor: accent,
        inactiveTrackColor: fill,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark
            ? AppColors.surfaceElevatedDark
            : AppColors.label,
        contentTextStyle: AppText.subheadline.copyWith(color: Colors.white),
        actionTextColor: isDark ? AppColors.accentDark : AppColors.accent,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdRadius),
      ),
      // The full-screen range picker's date row overflows narrow phones at
      // 20 pt, so it uses the 17 pt headline.
      datePickerTheme: DatePickerThemeData(
        backgroundColor: raisedSurface,
        surfaceTintColor: Colors.transparent,
        rangePickerHeaderHeadlineStyle: AppText.headline,
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(borderRadius: AppRadius.lgRadius),
        backgroundColor: raisedSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: AppText.title3.copyWith(color: ink),
        contentTextStyle: AppText.subheadline.copyWith(color: inkMuted),
      ),
      tooltipTheme: TooltipThemeData(
        textStyle: AppText.footnote.copyWith(
          color: isDark ? AppColors.label : Colors.white,
        ),
        decoration: BoxDecoration(
          color: isDark ? AppColors.labelDark : AppColors.label,
          borderRadius: AppRadius.smRadius,
        ),
      ),
      iconTheme: IconThemeData(color: ink),
    );
  }
}

/// Uses [inner]'s page transition, or none at all when the phone asks to
/// remove animations (Android "Remove animations", HIG Motion).
class _ReducedMotionTransitions extends PageTransitionsBuilder {
  final PageTransitionsBuilder inner;

  const _ReducedMotionTransitions(this.inner);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return inner.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}
