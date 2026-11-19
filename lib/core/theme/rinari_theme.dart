import 'package:flutter/material.dart';
import 'rinari_colors.dart';
import 'rinari_typography.dart';

/// Konfigurasi Tema ThemeData Global RINARI
class RinariTheme {
  /// Tema Terang Resmi (Light Mode)
  /// - Background: #FAF9F6
  /// - Primary Ink: #18181B
  /// - Secondary Ink: #71717A
  /// - Card Surface: #FFFFFF
  /// - Accent: #10B981 (Emerald Green)
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: RinariColors.lightBackground,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: RinariColors.brandPrimary,
        onPrimary: RinariColors.textInverse,
        secondary: RinariColors.emerald,
        onSecondary: Colors.white,
        error: RinariColors.expense,
        onError: Colors.white,
        surface: RinariColors.lightSurface,
        onSurface: RinariColors.lightPrimaryInk,
        surfaceContainerHighest: RinariColors.lightSurfaceVariant,
        outline: RinariColors.lightBorder,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: RinariColors.lightBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: RinariTypography.titleLarge.copyWith(color: RinariColors.lightPrimaryInk),
        iconTheme: const IconThemeData(color: RinariColors.lightPrimaryInk),
      ),
      cardTheme: CardThemeData(
        color: RinariColors.lightSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: RinariColors.lightBorder, width: 1.0),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: RinariColors.lightDivider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RinariColors.lightSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: RinariColors.lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: RinariColors.lightBorder),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: RinariColors.brandPrimary, width: 1.5),
        ),
        hintStyle: RinariTypography.bodyMedium.copyWith(color: RinariColors.lightSecondaryInk),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: RinariColors.brandPrimary,
          foregroundColor: RinariColors.textInverse,
          elevation: 0,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: RinariColors.brandPrimary,
          side: const BorderSide(color: RinariColors.lightBorder, width: 1.2),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  /// Tema Gelap Resmi (OLED Dark Mode)
  /// - Background: #0D0D0F
  /// - Primary Ink: #F4F4F5
  /// - Secondary Ink: #A1A1AA
  /// - Card Surface: #18181B
  /// - Accent: #10B981 (Emerald Green)
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: RinariColors.darkBackground,
      colorScheme: const ColorScheme(
        brightness: Brightness.dark,
        primary: RinariColors.emerald,
        onPrimary: RinariColors.darkBackground,
        secondary: RinariColors.emerald,
        onSecondary: RinariColors.darkBackground,
        error: RinariColors.expense,
        onError: Colors.white,
        surface: RinariColors.darkSurface,
        onSurface: RinariColors.darkPrimaryInk,
        surfaceContainerHighest: RinariColors.darkSurfaceVariant,
        outline: RinariColors.darkBorder,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: RinariColors.darkBackground,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: RinariTypography.titleLarge.copyWith(color: RinariColors.darkPrimaryInk),
        iconTheme: const IconThemeData(color: RinariColors.darkPrimaryInk),
      ),
      cardTheme: CardThemeData(
        color: RinariColors.darkSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: RinariColors.darkBorder, width: 1.0),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: RinariColors.darkDivider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RinariColors.darkSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: RinariColors.darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: RinariColors.darkBorder),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: RinariColors.emerald, width: 1.5),
        ),
        hintStyle: RinariTypography.bodyMedium.copyWith(color: RinariColors.darkSecondaryInk),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: RinariColors.emerald,
          foregroundColor: RinariColors.darkBackground,
          elevation: 0,
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: RinariColors.darkPrimaryInk,
          side: const BorderSide(color: RinariColors.darkBorder, width: 1.2),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
