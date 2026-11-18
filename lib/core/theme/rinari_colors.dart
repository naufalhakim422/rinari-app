import 'package:flutter/material.dart';

/// RINARI Design System Color Palette
/// Filosofi: Warm Ivory, Charcoal, Muted Green, Soft Terracotta, Subtle Sand.
class RinariColors {
  // Latar Belakang & Permukaan
  static const Color background = Color(0xFFFAF9F5);      // Warm Ivory
  static const Color surface = Color(0xFFFFFFFF);         // Pure Card Surface
  static const Color surfaceVariant = Color(0xFFF3F1EB);  // Subtle Sand Container
  static const Color surfaceParchment = Color(0xFFF6F4EC);// Journal Note Background
  static const Color surfaceSubtle = Color(0xFFEFECE5);

  // Teks & Kontras
  static const Color textPrimary = Color(0xFF1E1E24);     // Deep Charcoal
  static const Color textSecondary = Color(0xFF6B6A72);   // Muted Slate
  static const Color textTertiary = Color(0xFF9E9DA6);    // Subtle Hint
  static const Color textInverse = Color(0xFFFAF9F5);

  // Aksi & Identitas Merek
  static const Color brandPrimary = Color(0xFF2C3E35);    // Deep Forest Slate (Tombol Utama)
  static const Color brandPrimaryLight = Color(0xFFE8EDE9);
  static const Color brandAccent = Color(0xFF8A6D3B);     // Ochre Amber

  // Semantik Finansial
  static const Color income = Color(0xFF2E6F40);          // Muted Evergreen (+ Uang Masuk)
  static const Color incomeLight = Color(0xFFEBF5EE);
  static const Color expense = Color(0xFFC85A32);         // Soft Terracotta (- Uang Keluar)
  static const Color expenseLight = Color(0xFFFDF0EB);
  static const Color note = Color(0xFF8A6D3B);            // Warm Amber (Catatan Reflektif)
  static const Color noteLight = Color(0xFFFDF8EE);

  // Status Sinkronisasi
  static const Color syncOnline = Color(0xFF2E6F40);
  static const Color syncOffline = Color(0xFF75747C);
  static const Color syncPending = Color(0xFFC88232);
  static const Color syncError = Color(0xFFC85A32);

  // Garis Batas & Pembagi
  static const Color border = Color(0xFFE5E2D8);          // Subtle Border 1.0dp
  static const Color borderLight = Color(0xFFECEAE2);
  static const Color divider = Color(0xFFEFECE3);         // Fine Divider
}
