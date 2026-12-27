import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/reminder_item.dart';
import '../utils/security_sanitizer.dart';

/// Pemetaan nama singkatan hari ke konstanta weekday [DateTime].
const Map<String, int> kDayKeyToWeekday = {
  'Sen': DateTime.monday, // 1
  'Sel': DateTime.tuesday, // 2
  'Rab': DateTime.wednesday, // 3
  'Kam': DateTime.thursday, // 4
  'Jum': DateTime.friday, // 5
  'Sab': DateTime.saturday, // 6
  'Min': DateTime.sunday, // 7
};

/// Interface layanan notifikasi lokal untuk penjadwalan reminder jurnal RINARI.
abstract class NotificationService {
  /// Menginisialisasi plugin notifikasi, channels, dan konfigurasi timezone.
  Future<void> initialize();

  /// Meminta izin notifikasi runtime (Android 13+ / iOS).
  Future<bool> requestPermission();

  /// Memeriksa status izin notifikasi saat ini.
  Future<bool> hasPermission();

  /// Membuka halaman pengaturan notifikasi aplikasi di sistem operasi.
  Future<bool?> openNotificationSettings() async => null;

  /// Menjadwalkan pengingat jurnal tunggal secara spesifik.
  Future<void> scheduleReminder(ReminderItem reminder) async {}

  /// Menjadwalkan seluruh daftar pengingat jurnal aktif.
  Future<void> scheduleAllReminders(List<ReminderItem> reminders) async {}

  /// Membatalkan jadwal notifikasi untuk satu pengingat tertentu.
  Future<void> cancelReminder(String reminderId, {int? slotId}) async {}

  /// Membatalkan jadwal notifikasi legacy (algoritma hash lama) untuk satu pengingat tertentu.
  Future<void> cancelLegacyReminder(String reminderId) async {}

  /// Membatalkan seluruh notifikasi pengingat jurnal RINARI.
  Future<void> cancelAllReminders();

  /// Mendapatkan daftar ID notifikasi yang sedang tertunda/terjadwal.
  Future<List<int>> getPendingNotificationIds();

  /// Backward-compatible method: menjadwalkan pengingat jurnal harian.
  Future<void> scheduleJournalReminders({
    required TimeOfDay time,
    required Map<String, bool> days,
    required String title,
    required String body,
    ReminderSoundType soundType = ReminderSoundType.custom,
    String reminderId = 'rem_default',
  });
}

/// Implementasi konkret [NotificationService] menggunakan `flutter_local_notifications`
/// dan `timezone`.
class LocalNotificationService implements NotificationService {
  // Tiga Notification Channel independen sesuai pilihan nada dering
  static const String channelCustomId = 'rinari_reminder_custom_v1';
  static const String channelCustomName = 'RINARI Journal Reminder (Custom Sound)';
  static const String channelCustomDescription =
      'Daily reminders to log your financial transactions with RINARI melody.';

  static const String channelDefaultId = 'rinari_reminder_default_v1';
  static const String channelDefaultName =
      'RINARI Journal Reminder (Standard Sound)';
  static const String channelDefaultDescription =
      'Daily reminders to log your financial transactions with system default sound.';

  static const String channelSilentId = 'rinari_reminder_silent_v1';
  static const String channelSilentName = 'RINARI Journal Reminder (Silent)';
  static const String channelSilentDescription =
      'Discreet reminders without sound or vibration.';

  static const Duration _channelTimeout = Duration(milliseconds: 500);

  final FlutterLocalNotificationsPlugin _notificationsPlugin;
  final bool _autoConfigureTimezone;
  bool _isInitialized = false;

  /// Daftar ID jadwal untuk lingkungan pengujian otomatis (headless).
  final List<int> _testPendingIds = [];

  LocalNotificationService({
    FlutterLocalNotificationsPlugin? notificationsPlugin,
    bool autoConfigureTimezone = true,
  })  : _notificationsPlugin =
            notificationsPlugin ?? FlutterLocalNotificationsPlugin(),
        _autoConfigureTimezone = autoConfigureTimezone;

  bool get isInitialized => _isInitialized;

  /// Mendeteksi apakah aplikasi sedang dieksekusi di bawah lingkungan `flutter test`.
  static bool get isTestEnvironment {
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  /// Map internal untuk melacak slotId aktif per reminderId
  final Map<String, int> _reminderSlots = {};

  void registerReminderSlot(String reminderId, int? slotId) {
    if (slotId != null) {
      _reminderSlots[reminderId] = slotId;
    }
  }

  void unregisterReminderSlot(String reminderId) {
    _reminderSlots.remove(reminderId);
  }

  /// Menghitung ID notifikasi legacy berdasarkan algoritma hash lama.
  int getLegacyNotificationId(String reminderId, int weekday) {
    if (reminderId == 'rem_default') {
      return weekday; // 1..7
    }
    final baseHash = (reminderId.hashCode.abs() % 100000) + 1;
    return (baseHash * 10) + weekday;
  }

  /// Menghasilkan notification ID stabil dan bebas bentrok untuk setiap (reminder, weekday).
  ///
  /// Aturan alokasi:
  /// - Untuk reminder legacy 'rem_default' (atau slotId == 0), ID adalah integer weekday 1..7 langsung.
  /// - Untuk custom reminder dengan slotId >= 1, ID adalah (slotId * 10) + weekday (rentang >= 11).
  /// - Menjamin isolasi mutlak dari ID legacy 1..7 dan bebas tabrakan antar-reminder.
  int getNotificationId(String reminderId, int weekday, {int? slotId}) {
    if (reminderId == 'rem_default' || (slotId != null && slotId <= 0)) {
      return weekday; // 1..7
    }
    final effectiveSlot = slotId ?? _reminderSlots[reminderId];
    if (effectiveSlot != null && effectiveSlot > 0) {
      return (effectiveSlot * 10) + weekday;
    }
    // Fallback hashing lama jika slotId belum dialokasikan (transisi sebelum migrasi)
    final baseHash = (reminderId.hashCode.abs() % 100000) + 1;
    return (baseHash * 10) + weekday;
  }

  @override
  Future<void> initialize() async {
    if (_isInitialized) return;

    if (_autoConfigureTimezone) {
      await _configureLocalTimeZone();
    }

    if (isTestEnvironment) {
      _isInitialized = true;
      return;
    }

    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      );

      await _notificationsPlugin
          .initialize(settings: initSettings)
          .timeout(_channelTimeout);

      // Daftarkan ketiga notification channels di Android
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            channelCustomId,
            channelCustomName,
            description: channelCustomDescription,
            importance: Importance.high,
            sound: RawResourceAndroidNotificationSound('rinari_sound'),
            playSound: true,
            enableVibration: true,
          ),
        ).timeout(_channelTimeout);

        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            channelDefaultId,
            channelDefaultName,
            description: channelDefaultDescription,
            importance: Importance.high,
            playSound: true,
            enableVibration: true,
          ),
        ).timeout(_channelTimeout);

        await androidPlugin.createNotificationChannel(
          const AndroidNotificationChannel(
            channelSilentId,
            channelSilentName,
            description: channelSilentDescription,
            importance: Importance.low,
            playSound: false,
            enableVibration: false,
          ),
        ).timeout(_channelTimeout);
      }

      _isInitialized = true;
    } catch (e) {
      SecuritySanitizer.logDebugOnly('NotificationService: initialize error (${e.runtimeType})');
    }
  }

  Future<void> _configureLocalTimeZone() async {
    if (kIsWeb) return;
    try {
      tz.initializeTimeZones();
      if (isTestEnvironment) return;

      final TimezoneInfo tzInfo = await FlutterTimezone.getLocalTimezone()
          .timeout(_channelTimeout);
      final String timeZoneName = tzInfo.identifier;
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      SecuritySanitizer.logDebugOnly(
        'NotificationService: local timezone setup fallback (${e.runtimeType})',
      );
    }
  }

  @override
  Future<bool> requestPermission() async {
    if (isTestEnvironment) return true;

    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final granted = await androidPlugin
            .requestNotificationsPermission()
            .timeout(_channelTimeout);
        return granted ?? false;
      }

      final iosPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      if (iosPlugin != null) {
        final granted = await iosPlugin
            .requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )
            .timeout(_channelTimeout);
        return granted ?? false;
      }

      final macosPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin>();
      if (macosPlugin != null) {
        final granted = await macosPlugin
            .requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            )
            .timeout(_channelTimeout);
        return granted ?? false;
      }

      return true;
    } catch (e) {
      SecuritySanitizer.logDebugOnly(
        'NotificationService: requestPermission error (${e.runtimeType})',
      );
      return false;
    }
  }

  @override
  Future<bool> hasPermission() async {
    if (isTestEnvironment) return true;

    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        final enabled = await androidPlugin
            .areNotificationsEnabled()
            .timeout(_channelTimeout);
        return enabled ?? false;
      }

      return true;
    } catch (e) {
      SecuritySanitizer.logDebugOnly(
        'NotificationService: hasPermission check error (${e.runtimeType})',
      );
      return false;
    }
  }

  @override
  Future<bool?> openNotificationSettings() async {
    if (isTestEnvironment) return true;

    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin != null) {
        return await androidPlugin
            .openAppNotificationSettings()
            .timeout(_channelTimeout);
      }

      final iosPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      if (iosPlugin != null) {
        return await iosPlugin
            .openAppNotificationSettings()
            .timeout(_channelTimeout);
      }

      return true;
    } catch (e) {
      SecuritySanitizer.logDebugOnly(
        'NotificationService: openNotificationSettings error (${e.runtimeType})',
      );
      return false;
    }
  }

  NotificationDetails _createNotificationDetails(ReminderSoundType soundType) {
    final AndroidNotificationDetails androidDetails;
    final DarwinNotificationDetails darwinDetails;

    switch (soundType) {
      case ReminderSoundType.custom:
        androidDetails = const AndroidNotificationDetails(
          channelCustomId,
          channelCustomName,
          channelDescription: channelCustomDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          sound: RawResourceAndroidNotificationSound('rinari_sound'),
          playSound: true,
          enableVibration: true,
          showWhen: true,
        );
        darwinDetails = const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          sound: 'rinari_sound.wav',
        );
        break;

      case ReminderSoundType.defaultSound:
        androidDetails = const AndroidNotificationDetails(
          channelDefaultId,
          channelDefaultName,
          channelDescription: channelDefaultDescription,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
          showWhen: true,
        );
        darwinDetails = const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        );
        break;

      case ReminderSoundType.silent:
        androidDetails = const AndroidNotificationDetails(
          channelSilentId,
          channelSilentName,
          channelDescription: channelSilentDescription,
          importance: Importance.low,
          priority: Priority.low,
          icon: '@mipmap/ic_launcher',
          playSound: false,
          enableVibration: false,
          showWhen: true,
        );
        darwinDetails = const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: false,
          presentSound: false,
        );
        break;
    }

    return NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );
  }

  @visibleForTesting
  tz.TZDateTime nextInstanceOfWeekdayAndTime(
      int weekday, int hour, int minute) {
    return _nextInstanceOfWeekdayAndTime(weekday, hour, minute);
  }

  tz.TZDateTime _nextInstanceOfWeekdayAndTime(
      int weekday, int hour, int minute) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    while (scheduledDate.weekday != weekday || scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  @override
  Future<void> scheduleReminder(ReminderItem reminder) async {
    registerReminderSlot(reminder.id, reminder.slotId);

    if (!_isInitialized) {
      await initialize();
    }

    // Batalkan jadwal lama khusus reminder ini
    await cancelReminder(reminder.id, slotId: reminder.slotId);

    if (!reminder.isEnabled) return;

    if (isTestEnvironment) {
      for (final entry in reminder.days.entries) {
        if (entry.value == true) {
          final weekday = kDayKeyToWeekday[entry.key];
          if (weekday != null) {
            final id = getNotificationId(reminder.id, weekday, slotId: reminder.slotId);
            _testPendingIds.add(id);
          }
        }
      }
      return;
    }

    final details = _createNotificationDetails(reminder.soundType);

    for (final entry in reminder.days.entries) {
      if (entry.value == true) {
        final weekday = kDayKeyToWeekday[entry.key];
        if (weekday != null) {
          final id = getNotificationId(reminder.id, weekday, slotId: reminder.slotId);
          final scheduledDate = _nextInstanceOfWeekdayAndTime(
            weekday,
            reminder.time.hour,
            reminder.time.minute,
          );

          try {
            await _notificationsPlugin
                .zonedSchedule(
                  id: id,
                  title: reminder.title,
                  body: reminder.body,
                  scheduledDate: scheduledDate,
                  notificationDetails: details,
                  androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
                  matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
                )
                .timeout(_channelTimeout);
          } catch (e) {
            SecuritySanitizer.logDebugOnly(
              'NotificationService: zonedSchedule weekday $weekday error (${e.runtimeType})',
            );
          }
        }
      }
    }
  }

  @override
  Future<void> scheduleAllReminders(List<ReminderItem> reminders) async {
    if (!_isInitialized) {
      await initialize();
    }

    for (final rem in reminders) {
      registerReminderSlot(rem.id, rem.slotId);
    }

    await cancelAllReminders();

    for (final rem in reminders) {
      if (rem.isEnabled) {
        await scheduleReminder(rem);
      }
    }
  }

  @override
  Future<void> cancelReminder(String reminderId, {int? slotId}) async {
    final effectiveSlot = slotId ?? _reminderSlots[reminderId];
    final idsToCancel = <int>[];
    for (int weekday = 1; weekday <= 7; weekday++) {
      idsToCancel.add(getNotificationId(reminderId, weekday, slotId: effectiveSlot));
    }

    _testPendingIds.removeWhere((id) => idsToCancel.contains(id));

    if (isTestEnvironment) return;

    for (final id in idsToCancel) {
      try {
        await _notificationsPlugin.cancel(id: id).timeout(_channelTimeout);
      } catch (e) {
        SecuritySanitizer.logDebugOnly(
          'NotificationService: cancel reminder error (${e.runtimeType})',
        );
      }
    }
  }

  @override
  Future<void> cancelLegacyReminder(String reminderId) async {
    final idsToCancel = <int>[];
    for (int weekday = 1; weekday <= 7; weekday++) {
      idsToCancel.add(getLegacyNotificationId(reminderId, weekday));
    }

    _testPendingIds.removeWhere((id) => idsToCancel.contains(id));

    if (isTestEnvironment) return;

    for (final id in idsToCancel) {
      try {
        await _notificationsPlugin.cancel(id: id).timeout(_channelTimeout);
      } catch (e) {
        SecuritySanitizer.logDebugOnly(
          'NotificationService: cancelLegacyReminder error (${e.runtimeType})',
        );
      }
    }
  }

  @override
  Future<void> scheduleJournalReminders({
    required TimeOfDay time,
    required Map<String, bool> days,
    required String title,
    required String body,
    ReminderSoundType soundType = ReminderSoundType.custom,
    String reminderId = 'rem_default',
  }) async {
    final reminder = ReminderItem(
      id: reminderId,
      title: title,
      body: body,
      time: time,
      days: days,
      isEnabled: true,
      soundType: soundType,
    );
    await scheduleReminder(reminder);
  }

  @override
  Future<void> cancelAllReminders() async {
    _testPendingIds.clear();

    if (isTestEnvironment) return;

    try {
      await _notificationsPlugin.cancelAll().timeout(_channelTimeout);
    } catch (e) {
      SecuritySanitizer.logDebugOnly(
        'NotificationService: cancelAllReminders error (${e.runtimeType})',
      );
    }
  }

  @override
  Future<List<int>> getPendingNotificationIds() async {
    if (isTestEnvironment) {
      return List.unmodifiable(_testPendingIds);
    }

    try {
      final pending = await _notificationsPlugin
          .pendingNotificationRequests()
          .timeout(_channelTimeout);
      return pending.map((r) => r.id).toList();
    } catch (e) {
      SecuritySanitizer.logDebugOnly(
        'NotificationService: getPendingNotificationIds error (${e.runtimeType})',
      );
      return [];
    }
  }
}
