import 'package:flutter/material.dart';

/// RINARI Official Design System Color Palette
///
/// Spesifikasi Resmi:
/// - Light Mode:
///     Background: #FAF9F6
///     Primary Ink: #18181B
///     Secondary Ink: #71717A
///     Card Surface: #FFFFFF
/// - OLED Dark Mode:
///     Background: #0D0D0F
///     Primary Ink: #F4F4F5
///     Secondary Ink: #A1A1AA
///     Card Surface: #18181B
/// - Brand Accent:
///     Emerald Green: #10B981
class RinariColors {
  // === Aksen Merek Resmi (Emerald Green) ===
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldLight = Color(0xFFE6F7F0);
  static const Color emeraldDark = Color(0xFF0D9668);
  static const Color brandAccent = emerald; // #10B981

  // === Palet Resmi: Light Mode ===
  static const Color lightBackground = Color(0xFFFAF9F6);
  static const Color lightPrimaryInk = Color(0xFF18181B);
  static const Color lightSecondaryInk = Color(0xFF71717A);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceVariant = Color(0xFFF3F1EB);
  static const Color lightSurfaceParchment = Color(0xFFF6F4EC);
  static const Color lightBorder = Color(0xFFE5E2D8);
  static const Color lightBorderLight = Color(0xFFECEAE2);
  static const Color lightDivider = Color(0xFFEFECE3);

  // === Palet Resmi: OLED Dark Mode ===
  static const Color darkBackground = Color(0xFF0D0D0F);
  static const Color darkPrimaryInk = Color(0xFFF4F4F5);
  static const Color darkSecondaryInk = Color(0xFFA1A1AA);
  static const Color darkSurface = Color(0xFF18181B);
  static const Color darkSurfaceVariant = Color(0xFF222226);
  static const Color darkSurfaceParchment = Color(0xFF1C1C20);
  static const Color darkBorder = Color(0xFF27272A);
  static const Color darkBorderLight = Color(0xFF323238);
  static const Color darkDivider = Color(0xFF27272A);

  // === Default / Light Aliases (Kompatibilitas Penuh) ===
  static const Color background = lightBackground;
  static const Color surface = lightSurface;
  static const Color surfaceVariant = lightSurfaceVariant;
  static const Color surfaceParchment = lightSurfaceParchment;
  static const Color surfaceSubtle = Color(0xFFEFECE5);

  // Teks & Kontras
  static const Color textPrimary = lightPrimaryInk;
  static const Color textSecondary = lightSecondaryInk;
  static const Color textTertiary = Color(0xFFA1A1AA);
  static const Color textInverse = Color(0xFFFAF9F6);

  // Aksi & Identitas Merek
  static const Color brandPrimary = Color(0xFF2C3E35); // Deep Forest Slate (Tombol Utama)
  static const Color brandPrimaryLight = Color(0xFFE8EDE9);

  // Semantik Finansial
  static const Color income = Color(0xFF2E6F40);       // Muted Evergreen (+ Uang Masuk)
  static const Color incomeLight = Color(0xFFEBF5EE);
  static const Color expense = Color(0xFFC85A32);      // Soft Terracotta (- Uang Keluar)
  static const Color expenseLight = Color(0xFFFDF0EB);
  static const Color note = Color(0xFF8A6D3B);         // Warm Amber (Catatan Reflektif)
  static const Color noteLight = Color(0xFFFDF8EE);

  // Status Sinkronisasi
  static const Color syncOnline = Color(0xFF2E6F40);
  static const Color syncOffline = Color(0xFF75747C);
  static const Color syncPending = Color(0xFFC88232);
  static const Color syncError = Color(0xFFC85A32);
  static const Color warning = Color(0xFFC88232);       // Peringatan / Perlu Rekonsiliasi
  static const Color warningLight = Color(0xFFFDF8EE);

  // Garis Batas & Pembagi
  static const Color border = lightBorder;
  static const Color borderLight = lightBorderLight;
  static const Color divider = lightDivider;

  // === Resolusi Warna Dinamis Sesuai Tema Aktif (Context-Aware) ===
  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color backgroundOf(BuildContext context) =>
      Theme.of(context).scaffoldBackgroundColor;

  static Color surfaceOf(BuildContext context) =>
      Theme.of(context).cardTheme.color ??
      Theme.of(context).colorScheme.surface;

  static Color surfaceVariantOf(BuildContext context) =>
      Theme.of(context).colorScheme.surfaceContainerHighest;

  static Color surfaceParchmentOf(BuildContext context) =>
      isDark(context) ? darkSurfaceParchment : lightSurfaceParchment;

  static Color textPrimaryOf(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  static Color textSecondaryOf(BuildContext context) =>
      isDark(context) ? darkSecondaryInk : lightSecondaryInk;

  static Color borderOf(BuildContext context) =>
      Theme.of(context).colorScheme.outline;

  static Color dividerOf(BuildContext context) =>
      Theme.of(context).dividerTheme.color ?? (isDark(context) ? darkDivider : lightDivider);

  static Color cardShadowOf(BuildContext context) =>
      isDark(context) ? Colors.black.withOpacity(0.4) : lightPrimaryInk.withOpacity(0.04);
}
