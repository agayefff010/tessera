import 'package:flutter/material.dart';

import 'tarz_colors.dart';

/// Tətbiq səviyyəsində işıqlı və qaranlıq Material mövzuları.
abstract final class TarzTheme {
  static ThemeData light() {
    const c = TarzThemeColors.light;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: c.pageBg,
      dividerColor: c.divider,
      colorScheme: ColorScheme.light(
        primary: c.primaryButtonBg,
        onPrimary: c.primaryButtonFg,
        surface: c.surface,
        onSurface: c.ink,
        outline: c.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: c.inkMuted),
        hintStyle: TextStyle(color: c.inkMuted.withValues(alpha: 0.7)),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: c.ink),
        ),
      ),
      extensions: const [TarzThemeColors.light],
    );
  }

  static ThemeData dark() {
    const c = TarzThemeColors.dark;
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: c.pageBg,
      dividerColor: c.divider,
      colorScheme: ColorScheme.dark(
        primary: c.primaryButtonBg,
        onPrimary: c.primaryButtonFg,
        surface: c.surface,
        onSurface: c.ink,
        outline: c.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.surface,
        foregroundColor: c.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        labelStyle: TextStyle(color: c.inkMuted),
        hintStyle: TextStyle(color: c.inkMuted.withValues(alpha: 0.7)),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: c.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderSide: BorderSide(color: c.ink),
        ),
      ),
      extensions: const [TarzThemeColors.dark],
    );
  }
}
