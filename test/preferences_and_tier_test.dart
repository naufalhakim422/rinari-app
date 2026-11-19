import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:rinari_app/core/models/rinari_tier.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/widgets/rinari_avatar.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 1.5 & 1.5.1 Personalization, CSV & Avatar Tests', () {
    test('PreferencesService fallback defaults are valid including photo path', () {
      final service = PreferencesService();
      expect(service.getThemeMode(), ThemeMode.system);
      expect(service.getDateFormat(), 'dd/MM/yyyy');
      expect(service.getCurrency(), 'IDR (Rp)');
      expect(service.getLanguage(), 'Bahasa Indonesia');
      expect(service.getUserName(), 'Pengguna RINARI');
      expect(service.getUserAvatar(), 'rinari_monogram');
      expect(service.getUserPhotoPath(), null);
      expect(service.isReminderEnabled(), true);
      expect(service.getReminderTime(), const TimeOfDay(hour: 20, minute: 0));
    });

    test('RinariAvatarPreset contains 8 curated brand presets', () {
      expect(RinariAvatarPreset.all.length, 8);
      expect(RinariAvatarPreset.all.map((p) => p.id), containsAll([
        'rinari_monogram',
        'rinari_leaf',
        'rinari_vault',
        'rinari_growth',
        'rinari_compass',
        'rinari_journal',
        'rinari_zen',
        'rinari_user',
      ]));
      final found = RinariAvatarPreset.getById('rinari_leaf');
      expect(found.label, 'Daun Tumbuh');
    });

    test('RinariState profile and custom photo mutations work and persist', () async {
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

      // Profile with preset avatar
      state.updateProfile(name: 'Budi Santoso', avatar: 'rinari_vault');
      expect(state.userName, 'Budi Santoso');
      expect(state.userAvatar, 'rinari_vault');
      expect(state.hasCustomPhoto, false);

      // Set custom photo
      await state.setCustomPhoto('/tmp/test_photo.jpg');
      expect(state.hasCustomPhoto, true);
      expect(state.userPhotoPath, '/tmp/test_photo.jpg');

      // Remove custom photo
      await state.removeCustomPhoto();
      expect(state.hasCustomPhoto, false);
      expect(state.userPhotoPath, null);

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

    test('CSV export generates valid RFC-4180 formatted content without altering transactions', () {
      final state = RinariState();
      final initialTxCount = state.transactions.length;
      final initialBalances = state.wallets.map((w) => w.balance).toList();

      final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final expectedFileName = 'rinari_transactions_$dateStr.csv';
      expect(expectedFileName.startsWith('rinari_transactions_'), true);
      expect(expectedFileName.endsWith('.csv'), true);

      final csv = state.exportTransactionsAsCsv();

      expect(csv.isNotEmpty, true);
      expect(csv.contains('ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif'), true);
      expect(csv.contains('Kopi Arabika & Croissant'), true);
      expect(csv.contains('38000'), true);

      // Pastikan integritas transaksi tidak berubah sama sekali setelah ekspor
      expect(state.transactions.length, initialTxCount);
      expect(state.wallets.map((w) => w.balance).toList(), initialBalances);
    });

    test('Tier model exposes Free and upcoming Pro features cleanly', () {
      expect(RinariTier.free.label, 'Free');
      expect(RinariTier.pro.label, 'Pro');

      expect(TierFeature.freeFeatures.isNotEmpty, true);
      expect(TierFeature.upcomingProFeatures.isNotEmpty, true);
      expect(TierFeature.freeFeatures.every((f) => f.isAvailableInFree), true);
      expect(TierFeature.upcomingProFeatures.every((f) => f.isProUpcoming), true);
    });

    test('Reset all data clears transactions, photo path and restores initial state', () async {
      final state = RinariState();
      state.setThemeMode(ThemeMode.dark);
      state.updateProfile(name: 'Custom Name', avatar: 'rinari_leaf');
      await state.setCustomPhoto('/tmp/fake_photo.jpg');

      state.resetAllData();

      expect(state.userName, 'Pengguna RINARI');
      expect(state.userAvatar, 'rinari_monogram');
      expect(state.userPhotoPath, null);
      expect(state.hasCustomPhoto, false);
      expect(state.themeMode, ThemeMode.system);
      expect(state.dateFormat, 'dd/MM/yyyy');
      expect(state.activeWallets.length, 4);
    });
  });
}
