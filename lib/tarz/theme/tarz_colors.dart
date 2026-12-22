import 'package:flutter/material.dart';

/// Tarz mobil UI üçün rəng tokenları (Figma ilə uyğunlaşdırmaq asan olsun deyə mərkəzləşdirilib).
abstract final class TarzColors {
  static const Color background = Color(0xFFF7F7F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF121212);
  static const Color inkMuted = Color(0xFF6B6B6B);
  static const Color border = Color(0xFFE6E6E3);
  static const Color promoBar = Color(0xFF1A1A1A);
  static const Color accent = Color(0xFFC45A2B);
  static const Color heroOverlay = Color(0x66000000);
}

@immutable
class TarzThemeColors extends ThemeExtension<TarzThemeColors> {
  const TarzThemeColors({
    required this.isDark,
    required this.pageBg,
    required this.background,
    required this.surface,
    required this.surfaceSubtle,
    required this.fieldBg,
    required this.ink,
    required this.inkSecondary,
    required this.inkMuted,
    required this.border,
    required this.divider,
    required this.primaryButtonBg,
    required this.primaryButtonFg,
    required this.navBg,
    required this.navBorder,
    required this.navInactive,
  });

  final bool isDark;
  final Color pageBg;
  final Color background;
  final Color surface;
  final Color surfaceSubtle;
  final Color fieldBg;
  final Color ink;
  final Color inkSecondary;
  final Color inkMuted;
  final Color border;
  final Color divider;
  final Color primaryButtonBg;
  final Color primaryButtonFg;
  final Color navBg;
  final Color navBorder;
  final Color navInactive;

  static const TarzThemeColors light = TarzThemeColors(
    isDark: false,
    pageBg: Color(0xFFFFFFFF),
    background: Color(0xFFF7F7F5),
    surface: Color(0xFFFFFFFF),
    surfaceSubtle: Color(0xFFF7F7F7),
    fieldBg: Color(0xFFF2F2EF),
    ink: Color(0xFF121212),
    inkSecondary: Color(0xFF2D2D2D),
    inkMuted: Color(0xFF6B6B6B),
    border: Color(0xFFE6E6E3),
    divider: Color(0xFFEEEEEE),
    primaryButtonBg: Color(0xFF121212),
    primaryButtonFg: Color(0xFFFFFFFF),
    navBg: Color(0xFFFFFFFF),
    navBorder: Color(0xFFEEEEEE),
    navInactive: Color(0xFFB0B0B0),
  );

  static const TarzThemeColors dark = TarzThemeColors(
    isDark: true,
    pageBg: Color(0xFF0F0F10),
    background: Color(0xFF141416),
    surface: Color(0xFF1A1A1E),
    surfaceSubtle: Color(0xFF202025),
    fieldBg: Color(0xFF242429),
    ink: Color(0xFFF4F4F5),
    inkSecondary: Color(0xFFE4E4E7),
    inkMuted: Color(0xFFA1A1AA),
    border: Color(0xFF2E2E35),
    divider: Color(0xFF27272C),
    primaryButtonBg: Color(0xFFF4F4F5),
    primaryButtonFg: Color(0xFF121212),
    navBg: Color(0xFF141416),
    navBorder: Color(0xFF27272C),
    navInactive: Color(0xFF71717A),
  );

  @override
  TarzThemeColors copyWith({
    bool? isDark,
    Color? pageBg,
    Color? background,
    Color? surface,
    Color? surfaceSubtle,
    Color? fieldBg,
    Color? ink,
    Color? inkSecondary,
    Color? inkMuted,
    Color? border,
    Color? divider,
    Color? primaryButtonBg,
    Color? primaryButtonFg,
    Color? navBg,
    Color? navBorder,
    Color? navInactive,
  }) {
    return TarzThemeColors(
      isDark: isDark ?? this.isDark,
      pageBg: pageBg ?? this.pageBg,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      fieldBg: fieldBg ?? this.fieldBg,
      ink: ink ?? this.ink,
      inkSecondary: inkSecondary ?? this.inkSecondary,
      inkMuted: inkMuted ?? this.inkMuted,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      primaryButtonBg: primaryButtonBg ?? this.primaryButtonBg,
      primaryButtonFg: primaryButtonFg ?? this.primaryButtonFg,
      navBg: navBg ?? this.navBg,
      navBorder: navBorder ?? this.navBorder,
      navInactive: navInactive ?? this.navInactive,
    );
  }

  @override
  TarzThemeColors lerp(ThemeExtension<TarzThemeColors>? other, double t) {
    if (other is! TarzThemeColors) return this;
    return TarzThemeColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      pageBg: Color.lerp(pageBg, other.pageBg, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      fieldBg: Color.lerp(fieldBg, other.fieldBg, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSecondary: Color.lerp(inkSecondary, other.inkSecondary, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      primaryButtonBg: Color.lerp(primaryButtonBg, other.primaryButtonBg, t)!,
      primaryButtonFg: Color.lerp(primaryButtonFg, other.primaryButtonFg, t)!,
      navBg: Color.lerp(navBg, other.navBg, t)!,
      navBorder: Color.lerp(navBorder, other.navBorder, t)!,
      navInactive: Color.lerp(navInactive, other.navInactive, t)!,
    );
  }
}

extension TarzColorsContext on BuildContext {
  TarzThemeColors get tarzColors =>
      Theme.of(this).extension<TarzThemeColors>() ?? TarzThemeColors.light;
}
