import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  SharedPreferences? _prefs;

  Future<void> init() async {
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Fallback untuk environment test headless
      _prefs = null;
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
    await _prefs?.setString(_keyThemeMode, str);
  }

  // --- DATE FORMAT ---
  String getDateFormat() {
    return _prefs?.getString(_keyDateFormat) ?? 'dd/MM/yyyy';
  }

  Future<void> setDateFormat(String format) async {
    await _prefs?.setString(_keyDateFormat, format);
  }

  // --- CURRENCY ---
  String getCurrency() {
    return _prefs?.getString(_keyCurrency) ?? 'IDR (Rp)';
  }

  Future<void> setCurrency(String currency) async {
    await _prefs?.setString(_keyCurrency, currency);
  }

  // --- LANGUAGE ---
  String getLanguage() {
    return _prefs?.getString(_keyLanguage) ?? 'Bahasa Indonesia';
  }

  Future<void> setLanguage(String lang) async {
    await _prefs?.setString(_keyLanguage, lang);
  }

  // --- USER PROFILE ---
  String getUserName() {
    return _prefs?.getString(_keyUserName) ?? 'Pengguna RINARI';
  }

  Future<void> setUserName(String name) async {
    await _prefs?.setString(_keyUserName, name);
  }

  String getUserAvatar() {
    return _prefs?.getString(_keyUserAvatar) ?? 'rinari_monogram';
  }

  Future<void> setUserAvatar(String avatar) async {
    await _prefs?.setString(_keyUserAvatar, avatar);
  }

  String? getUserPhotoPath() {
    return _prefs?.getString(_keyUserPhotoPath);
  }

  Future<void> setUserPhotoPath(String? path) async {
    if (path == null) {
      await _prefs?.remove(_keyUserPhotoPath);
    } else {
      await _prefs?.setString(_keyUserPhotoPath, path);
    }
  }

  // --- REMINDER ---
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
    final defaultDays = {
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
  Future<void> clearAll() async {
    await _prefs?.clear();
  }
}
