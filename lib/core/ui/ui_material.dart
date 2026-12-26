import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'ui_theme.dart';

/// Dresses the stock Material pieces the phone app still uses — dialogs, date
/// pickers, snack bars, tooltips — in the redesign's shapes and colours.
///
/// Applied on top of [AppTheme] in `app.dart`, so the macOS app, which uses
/// [AppTheme] directly, looks exactly as it did.
ThemeData uiTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = dark ? AppTheme.dark() : AppTheme.light();
  final ui = dark ? UiPalette.dark : UiPalette.light;
  RoundedRectangleBorder round(double r) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(r));
  const action = Size(64, 48);

  return base.copyWith(
    extensions: [...base.extensions.values, ui],
    scaffoldBackgroundColor: ui.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: UiPalette.primary,
      selectionColor: tint(UiPalette.primary, 26),
      selectionHandleColor: UiPalette.primary,
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: ui.popup,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: round(30),
      titleTextStyle: sora(20, 28, weight: FontWeight.w600, color: ui.text),
      contentTextStyle: inter(15, 22, color: dark ? ui.text : ui.dim),
      actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: UiPalette.primaryDeep,
        foregroundColor: Colors.white,
        minimumSize: action,
        shape: round(17),
        textStyle: inter(14, 20, weight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ui.primaryText,
        minimumSize: action,
        shape: round(17),
        textStyle: inter(14, 20, weight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? ui.popupFill : ui.fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      labelStyle: inter(15, 20, color: ui.dim),
      hintStyle: inter(15, 20, color: ui.dim),
      helperStyle: inter(13, 18, color: ui.dim),
      helperMaxLines: 3,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(17),
        borderSide: const BorderSide(color: UiPalette.primary, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: dark ? ui.pill : UiPalette.navPlum,
      contentTextStyle: inter(
        14,
        20,
        weight: FontWeight.w500,
        color: Colors.white,
      ),
      actionTextColor: const Color(0xFFC7C9FF),
      elevation: 0,
      shape: round(20),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
    ),
    datePickerTheme: base.datePickerTheme.copyWith(
      backgroundColor: ui.popup,
      headerBackgroundColor: ui.popup,
      headerForegroundColor: ui.text,
      headerHeadlineStyle: sora(24, 32, weight: FontWeight.w600),
      rangePickerBackgroundColor: ui.bg,
      rangePickerHeaderBackgroundColor: ui.bg,
      rangePickerHeaderForegroundColor: ui.text,
      rangePickerHeaderHeadlineStyle: sora(22, 30, weight: FontWeight.w600),
      rangeSelectionBackgroundColor: tint(UiPalette.primary, 16),
      weekdayStyle: inter(13, 18, color: ui.dim),
      dayStyle: inter(14, 20, weight: FontWeight.w500),
      yearStyle: inter(14, 20, weight: FontWeight.w500),
      dividerColor: Colors.transparent,
      elevation: 0,
      shape: round(30),
      dayShape: WidgetStatePropertyAll(round(15)),
      todayForegroundColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : ui.primaryText,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? ui.popupFill : ui.fill,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide.none,
        ),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: dark ? ui.pill : UiPalette.navPlum,
        borderRadius: BorderRadius.circular(12),
      ),
      textStyle: inter(13, 18, color: Colors.white),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.symmetric(horizontal: 24),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: UiPalette.primary,
    ),
  );
}
