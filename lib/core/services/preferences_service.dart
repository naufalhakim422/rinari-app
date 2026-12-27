import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/reminder_item.dart';
import '../utils/security_sanitizer.dart';

class PreferencesService {
  static const String _keyThemeMode = 'rinari_pref_theme_mode';
  static const String _keyDateFormat = 'rinari_pref_date_format';
  static const String _keyCurrency = 'rinari_pref_currency';
  static const String _keyLanguage = 'rinari_pref_language';
  static const String _keyUserName = 'rinari_pref_user_name';
  static const String _keyUserAvatar = 'rinari_pref_user_avatar';
  static const String _keyUserPhotoPath = 'rinari_pref_user_photo_path';
  static const String _keyReminderEnabled = 'rinari_pref_reminder_enabled';
  static const String _keyReminderHour = 'rinari_pref_reminder_hour';
  static const String _keyReminderMinute = 'rinari_pref_reminder_minute';
  static const String _keyReminderDays = 'rinari_pref_reminder_days';
  static const String _keyReminderList = 'rinari_pref_reminder_list';
  static const String _keyNextReminderSlotId = 'rinari_pref_next_reminder_slot_id';

  SharedPreferences? _prefs;
  Future<void>? _initFuture;

  bool get isInitialized => _prefs != null;

  Future<void> init() async {
    if (_prefs != null) return;
    if (_initFuture != null) return _initFuture!;
    _initFuture = _performInit();
    try {
      await _initFuture;
    } finally {
      _initFuture = null;
    }
  }

  Future<void> _performInit() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Fallback untuk environment test headless
      _prefs = null;
    }
  }

  Future<void> _writeStringStrict(String key, String value, String fieldLabel) async {
    await init();
    if (_prefs == null) {
      throw StateError('PREFERENCES_UNAVAILABLE: SharedPreferences tidak tersedia saat menyimpan $fieldLabel.');
    }
    final ok = await _prefs!.setString(key, value);
    if (!ok) {
      throw StateError('PREFERENCES_WRITE_FAILED: Gagal menyimpan $fieldLabel.');
    }
  }

  Future<void> _removeKeyStrict(String key, String fieldLabel) async {
    await init();
    if (_prefs == null) {
      throw StateError('PREFERENCES_UNAVAILABLE: SharedPreferences tidak tersedia saat menghapus $fieldLabel.');
    }
    if (!_prefs!.containsKey(key)) return;
    final ok = await _prefs!.remove(key);
    if (!ok) {
      throw StateError('PREFERENCES_WRITE_FAILED: Gagal menghapus $fieldLabel.');
    }
  }

  // --- THEME MODE ---
  ThemeMode getThemeMode() {
    final val = _prefs?.getString(_keyThemeMode);
    if (val == 'light') return ThemeMode.light;
    if (val == 'dark') return ThemeMode.dark;
    return ThemeMode.system;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    String str = 'system';
    if (mode == ThemeMode.light) str = 'light';
    if (mode == ThemeMode.dark) str = 'dark';
    await _writeStringStrict(_keyThemeMode, str, 'mode tampilan');
  }

  // --- DATE FORMAT ---
  String getDateFormat() {
    return _prefs?.getString(_keyDateFormat) ?? 'dd/MM/yyyy';
  }

  Future<void> setDateFormat(String format) async {
    await _writeStringStrict(_keyDateFormat, format, 'format tanggal');
  }

  // --- CURRENCY ---
  String getCurrency() {
    return _prefs?.getString(_keyCurrency) ?? 'IDR (Rp)';
  }

  Future<void> setCurrency(String currency) async {
    await _writeStringStrict(_keyCurrency, currency, 'preferensi mata uang');
  }

  // --- LANGUAGE ---
  String getLanguage() {
    return _prefs?.getString(_keyLanguage) ?? 'Bahasa Indonesia';
  }

  Future<void> setLanguage(String lang) async {
    await _writeStringStrict(_keyLanguage, lang, 'bahasa aplikasi');
  }

  // --- USER PROFILE ---
  String getUserName() {
    return _prefs?.getString(_keyUserName) ?? 'Pengguna RINARI';
  }

  Future<void> setUserName(String name) async {
    await _writeStringStrict(_keyUserName, name, 'nama pengguna');
  }

  String getUserAvatar() {
    return _prefs?.getString(_keyUserAvatar) ?? 'rinari_monogram';
  }

  Future<void> setUserAvatar(String avatar) async {
    await _writeStringStrict(_keyUserAvatar, avatar, 'avatar pengguna');
  }

  String? getUserPhotoPath() {
    return _prefs?.getString(_keyUserPhotoPath);
  }

  Future<void> setUserPhotoPath(String? path) async {
    if (path == null) {
      await _removeKeyStrict(_keyUserPhotoPath, 'foto profil');
    } else {
      await _writeStringStrict(_keyUserPhotoPath, path, 'foto profil');
    }
  }

  /// Menyimpan seluruh atribut profil secara konsisten; rollback ke nilai sebelumnya
  /// apabila salah satu kunci gagal ditulis agar SharedPreferences tetap sinkron.
  Future<void> saveProfilePreferences({
    required String name,
    required String avatar,
    String? photoPath,
  }) async {
    await init();
    if (_prefs == null) {
      throw StateError('PREFERENCES_UNAVAILABLE: SharedPreferences tidak tersedia saat menyimpan profil.');
    }
    final oldName = _prefs!.getString(_keyUserName);
    final oldAvatar = _prefs!.getString(_keyUserAvatar);
    final oldPhoto = _prefs!.getString(_keyUserPhotoPath);

    try {
      await setUserName(name);
      await setUserAvatar(avatar);
      await setUserPhotoPath(photoPath);
    } catch (_) {
      try {
        if (oldName == null) {
          await _prefs!.remove(_keyUserName);
        } else {
          await _prefs!.setString(_keyUserName, oldName);
        }
        if (oldAvatar == null) {
          await _prefs!.remove(_keyUserAvatar);
        } else {
          await _prefs!.setString(_keyUserAvatar, oldAvatar);
        }
        if (oldPhoto == null) {
          await _prefs!.remove(_keyUserPhotoPath);
        } else {
          await _prefs!.setString(_keyUserPhotoPath, oldPhoto);
        }
      } catch (_) {}
      rethrow;
    }
  }

  // --- MULTIPLE CUSTOM REMINDERS ---
  List<ReminderItem> getReminders() {
    final rawList = _prefs?.getString(_keyReminderList);
    if (rawList != null && rawList.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawList);
        if (decoded is List) {
          return decoded
              .map((e) => ReminderItem.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList();
        }
      } catch (e) {
        SecuritySanitizer.logDebugOnly(
          'PreferencesService: failed to decode reminders list (${e.runtimeType})',
        );
      }
    }

    // Fallback / migrasi mundur dari preferensi legacy
    final legacyItem = ReminderItem(
      id: 'rem_default',
      slotId: 0,
      title: 'Jurnal Keuangan RINARI',
      body:
          'Ada pengeluaran atau pemasukan yang belum dicatat hari ini? Yuk luangkan waktu sejenak.',
      time: getReminderTime(),
      days: getReminderDays(),
      isEnabled: isReminderEnabled(),
      soundType: ReminderSoundType.custom,
    );
    return [legacyItem];
  }

  /// Mengambil kandidat slot ID berikutnya dari persistence.
  int getNextSlotCandidate() {
    return _prefs?.getInt(_keyNextReminderSlotId) ?? 1;
  }

  /// Menyimpan kandidat slot ID berikutnya secara persisten.
  Future<bool> setNextReminderSlotId(int nextSlot) async {
    return await _prefs?.setInt(_keyNextReminderSlotId, nextSlot) ?? false;
  }

  /// Mengalokasikan slot integer ID unik yang stabil dan belum pernah dipakai.
  /// Memeriksa ID yang sudah digunakan sebelum memberikan slot baru.
  Future<int> allocateReminderSlot({List<ReminderItem>? currentReminders}) async {
    final reminders = currentReminders ?? getReminders();
    final usedSlots = reminders
        .map((r) => r.slotId)
        .whereType<int>()
        .where((s) => s > 0)
        .toSet();

    int candidate = _prefs?.getInt(_keyNextReminderSlotId) ?? 1;
    if (candidate < 1) candidate = 1;

    while (usedSlots.contains(candidate)) {
      candidate++;
    }

    final success = await _prefs?.setInt(_keyNextReminderSlotId, candidate + 1) ?? false;
    if (!success && _prefs != null) {
      throw StateError('PERSISTENCE_FAILURE: Gagal menyimpan next slot ID ke SharedPreferences');
    }
    return candidate;
  }

  Future<bool> saveReminders(List<ReminderItem> reminders) async {
    try {
      final jsonList = reminders.map((r) => r.toJson()).toList();
      final str = jsonEncode(jsonList);
      final success = await _prefs?.setString(_keyReminderList, str) ?? false;
      if (!success && _prefs != null) {
        SecuritySanitizer.logDebugOnly('PreferencesService: failed to save reminders');
        return false;
      }

      // Sinkronisasi preferensi legacy dengan item pertama jika ada
      if (reminders.isNotEmpty) {
        final first = reminders.first;
        await _prefs?.setBool(_keyReminderEnabled, first.isEnabled);
        await _prefs?.setInt(_keyReminderHour, first.time.hour);
        await _prefs?.setInt(_keyReminderMinute, first.time.minute);
        await setReminderDays(first.days);
      } else {
        await _prefs?.setBool(_keyReminderEnabled, false);
      }
      return true;
    } catch (e) {
      SecuritySanitizer.logDebugOnly(
        'PreferencesService: failed to save reminders (${e.runtimeType})',
      );
      return false;
    }
  }

  // --- LEGACY REMINDER GETTERS/SETTERS (BACKWARD COMPATIBILITY) ---
  bool isReminderEnabled() {
    return _prefs?.getBool(_keyReminderEnabled) ?? true;
  }

  Future<void> setReminderEnabled(bool enabled) async {
    await _prefs?.setBool(_keyReminderEnabled, enabled);
  }

  TimeOfDay getReminderTime() {
    final h = _prefs?.getInt(_keyReminderHour) ?? 20;
    final m = _prefs?.getInt(_keyReminderMinute) ?? 0;
    return TimeOfDay(hour: h, minute: m);
  }

  Future<void> setReminderTime(TimeOfDay time) async {
    await _prefs?.setInt(_keyReminderHour, time.hour);
    await _prefs?.setInt(_keyReminderMinute, time.minute);
  }

  Map<String, bool> getReminderDays() {
    final raw = _prefs?.getString(_keyReminderDays);
    const defaultDays = {
      'Sen': true,
      'Sel': true,
      'Rab': true,
      'Kam': true,
      'Jum': true,
      'Sab': true,
      'Min': true,
    };
    if (raw == null) return defaultDays;
    final activeList = raw.split(',');
    return {
      'Sen': activeList.contains('Sen'),
      'Sel': activeList.contains('Sel'),
      'Rab': activeList.contains('Rab'),
      'Kam': activeList.contains('Kam'),
      'Jum': activeList.contains('Jum'),
      'Sab': activeList.contains('Sab'),
      'Min': activeList.contains('Min'),
    };
  }

  Future<void> setReminderDays(Map<String, bool> days) async {
    final active = days.entries.where((e) => e.value).map((e) => e.key).join(',');
    await _prefs?.setString(_keyReminderDays, active);
  }

  // --- RESET ALL ---
  /// Menghapus kunci profil & pengingat saat reset data pengguna.
  /// Preferensi non-finansial (bahasa aplikasi, kunci eksternal, serta tampilan/mata uang
  /// bila [preserveNonFinancialPreferences] = true) tetap dipertahankan.
  Future<void> clearFinancialAndProfileData({
    bool preserveNonFinancialPreferences = true,
  }) async {
    await init();
    if (_prefs == null) {
      throw StateError('PREFERENCES_UNAVAILABLE: SharedPreferences tidak tersedia saat reset.');
    }

    final keysToRemove = <String>[
      _keyUserName,
      _keyUserAvatar,
      _keyUserPhotoPath,
      _keyReminderEnabled,
      _keyReminderHour,
      _keyReminderMinute,
      _keyReminderDays,
      _keyReminderList,
      _keyNextReminderSlotId,
      if (!preserveNonFinancialPreferences) ...[
        _keyThemeMode,
        _keyDateFormat,
        _keyCurrency,
      ],
    ];

    for (final key in keysToRemove) {
      if (_prefs!.containsKey(key)) {
        final ok = await _prefs!.remove(key);
        if (!ok) {
          throw StateError('PREFERENCES_WRITE_FAILED: Gagal menghapus kunci preferensi $key.');
        }
      }
    }
  }

  Future<void> clearAll() async {
    await clearFinancialAndProfileData(preserveNonFinancialPreferences: false);
  }
}
