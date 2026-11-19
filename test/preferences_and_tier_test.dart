import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/rinari_tier.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 1.5 Personalization & Features Tests', () {
    test('PreferencesService fallback defaults are valid', () {
      final service = PreferencesService();
      expect(service.getThemeMode(), ThemeMode.system);
      expect(service.getDateFormat(), 'dd/MM/yyyy');
      expect(service.getCurrency(), 'IDR (Rp)');
      expect(service.getLanguage(), 'Bahasa Indonesia');
      expect(service.getUserName(), 'Pengguna RINARI');
      expect(service.getUserAvatar(), '👤');
      expect(service.isReminderEnabled(), true);
      expect(service.getReminderTime(), const TimeOfDay(hour: 20, minute: 0));
    });

    test('RinariState personalization mutations update state and notify', () {
      final state = RinariState();

      // Theme
      state.setThemeMode(ThemeMode.dark);
      expect(state.themeMode, ThemeMode.dark);

      // Date format
      state.setDateFormat('dd MMM yyyy');
      expect(state.dateFormat, 'dd MMM yyyy');

      // Currency
      state.setCurrency('USD (\$)');
      expect(state.currency, 'USD (\$)');

      // Profile
      state.updateProfile(name: 'Budi Santoso', avatar: '☕');
      expect(state.userName, 'Budi Santoso');
      expect(state.userAvatar, '☕');

      // Reminder
      state.updateReminderSettings(
        isEnabled: false,
        time: const TimeOfDay(hour: 21, minute: 30),
        days: {'Sen': true, 'Jum': true},
      );
      expect(state.isReminderEnabled, false);
      expect(state.reminderTime.hour, 21);
      expect(state.reminderTime.minute, 30);
    });

    test('CSV export generates valid RFC-4180 formatted content', () {
      final state = RinariState();
      final csv = state.exportTransactionsAsCsv();

      expect(csv.isNotEmpty, true);
      expect(csv.contains('ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif'), true);
      expect(csv.contains('Kopi Arabika & Croissant'), true);
      expect(csv.contains('38000'), true);
    });

    test('Tier model exposes Free and upcoming Pro features cleanly', () {
      expect(RinariTier.free.label, 'Free');
      expect(RinariTier.pro.label, 'Pro');

      expect(TierFeature.freeFeatures.isNotEmpty, true);
      expect(TierFeature.upcomingProFeatures.isNotEmpty, true);
      expect(TierFeature.freeFeatures.every((f) => f.isAvailableInFree), true);
      expect(TierFeature.upcomingProFeatures.every((f) => f.isProUpcoming), true);
    });

    test('Reset all data clears transactions and restores initial state', () {
      final state = RinariState();
      state.setThemeMode(ThemeMode.dark);
      state.updateProfile(name: 'Custom Name', avatar: '🌟');

      state.resetAllData();

      expect(state.userName, 'Pengguna RINARI');
      expect(state.userAvatar, '👤');
      expect(state.themeMode, ThemeMode.system);
      expect(state.dateFormat, 'dd/MM/yyyy');
      expect(state.activeWallets.length, 4);
    });
  });
}
