import 'package:flutter/material.dart';
import 'rinari_colors.dart';
import 'rinari_typography.dart';

/// Konfigurasi Tema ThemeData Global RINARI
class RinariTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: RinariColors.background,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: RinariColors.brandPrimary,
        onPrimary: RinariColors.textInverse,
        secondary: RinariColors.brandAccent,
        onSecondary: RinariColors.textInverse,
        error: RinariColors.expense,
        onError: RinariColors.textInverse,
        surface: RinariColors.surface,
        onSurface: RinariColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: RinariColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: RinariTypography.titleLarge,
        iconTheme: IconThemeData(color: RinariColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: RinariColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: RinariColors.border, width: 1.0),
        ),
        margin: EdgeInsets.zero,
      ),
      dividerTheme: const DividerThemeData(
        color: RinariColors.divider,
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: RinariColors.surfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: RinariColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: RinariColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: RinariColors.brandPrimary, width: 1.5),
        ),
        hintStyle: RinariTypography.bodyMedium.copyWith(color: RinariColors.textTertiary),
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
          side: const BorderSide(color: RinariColors.border, width: 1.2),
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
