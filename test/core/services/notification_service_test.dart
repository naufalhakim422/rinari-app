import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/reminder_item.dart';
import 'package:rinari_app/core/services/notification_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Mock NotificationService untuk verifikasi pemanggilan API dan state
class MockNotificationService implements NotificationService {
  bool initialized = false;
  bool permissionGranted = true;
  int initializeCallCount = 0;
  int requestPermissionCallCount = 0;
  int hasPermissionCallCount = 0;
  int openSettingsCallCount = 0;
  int cancelAllCallCount = 0;
  int scheduleCallCount = 0;
  int cancelReminderCallCount = 0;

  TimeOfDay? lastScheduledTime;
  Map<String, bool>? lastScheduledDays;
  String? lastTitle;
  String? lastBody;
  List<int> scheduledIds = [];
  List<ReminderItem> scheduledReminders = [];

  @override
  Future<void> initialize() async {
    initialized = true;
    initializeCallCount++;
  }

  @override
  Future<bool> requestPermission() async {
    requestPermissionCallCount++;
    return permissionGranted;
  }

  @override
  Future<bool> hasPermission() async {
    hasPermissionCallCount++;
    return permissionGranted;
  }

  @override
  Future<bool?> openNotificationSettings() async {
    openSettingsCallCount++;
    return true;
  }

  @override
  Future<void> scheduleReminder(ReminderItem reminder) async {
    await cancelReminder(reminder.id, slotId: reminder.slotId);
    scheduleCallCount++;
    lastScheduledTime = reminder.time;
    lastScheduledDays = Map.from(reminder.days);
    lastTitle = reminder.title;
    lastBody = reminder.body;
    scheduledReminders.removeWhere((r) => r.id == reminder.id);
    if (reminder.isEnabled) {
      scheduledReminders.add(reminder);
      for (final entry in reminder.days.entries) {
        if (entry.value == true) {
          final weekday = kDayKeyToWeekday[entry.key];
          if (weekday != null) {
            final id = (reminder.id == 'rem_default' || (reminder.slotId != null && reminder.slotId! <= 0))
                ? weekday
                : (reminder.slotId != null && reminder.slotId! > 0)
                    ? (reminder.slotId! * 10) + weekday
                    : ((reminder.id.hashCode.abs() % 100000) + 1) * 10 + weekday;
            scheduledIds.add(id);
          }
        }
      }
    }
  }

  @override
  Future<void> scheduleAllReminders(List<ReminderItem> reminders) async {
    for (final rem in reminders) {
      await scheduleReminder(rem);
    }
  }

  @override
  Future<void> cancelReminder(String reminderId, {int? slotId}) async {
    cancelReminderCallCount++;
    final target = scheduledReminders.where((r) => r.id == reminderId).firstOrNull;
    final effectiveSlot = slotId ?? target?.slotId;
    scheduledReminders.removeWhere((r) => r.id == reminderId);
    if (reminderId == 'rem_default' || (effectiveSlot != null && effectiveSlot <= 0)) {
      scheduledIds.removeWhere((id) => id >= 1 && id <= 7);
    } else if (effectiveSlot != null && effectiveSlot > 0) {
      final minId = effectiveSlot * 10 + 1;
      final maxId = effectiveSlot * 10 + 7;
      scheduledIds.removeWhere((id) => id >= minId && id <= maxId);
    } else {
      final base = (reminderId.hashCode.abs() % 100000) + 1;
      scheduledIds
          .removeWhere((id) => id >= base * 10 + 1 && id <= base * 10 + 7);
    }
  }

  @override
  Future<void> cancelLegacyReminder(String reminderId) async {
    if (reminderId == 'rem_default') {
      scheduledIds.removeWhere((id) => id >= 1 && id <= 7);
    } else {
      final base = (reminderId.hashCode.abs() % 100000) + 1;
      scheduledIds
          .removeWhere((id) => id >= base * 10 + 1 && id <= base * 10 + 7);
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
    cancelAllCallCount++;
    scheduledIds.clear();
    scheduledReminders.clear();
  }

  @override
  Future<List<int>> getPendingNotificationIds() async {
    return List.from(scheduledIds);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('NotificationService Domain & Day Mapping', () {
    test('kDayKeyToWeekday maps all 7 days to standard DateTime weekdays (1..7)', () {
      expect(kDayKeyToWeekday['Sen'], DateTime.monday); // 1
      expect(kDayKeyToWeekday['Sel'], DateTime.tuesday); // 2
      expect(kDayKeyToWeekday['Rab'], DateTime.wednesday); // 3
      expect(kDayKeyToWeekday['Kam'], DateTime.thursday); // 4
      expect(kDayKeyToWeekday['Jum'], DateTime.friday); // 5
      expect(kDayKeyToWeekday['Sab'], DateTime.saturday); // 6
      expect(kDayKeyToWeekday['Min'], DateTime.sunday); // 7
      expect(kDayKeyToWeekday.length, 7);
    });

    test('Stable notification IDs correspond directly to weekday integers 1..7', () {
      final days = {
        'Sen': true,
        'Sel': false,
        'Rab': true,
        'Kam': false,
        'Jum': true,
        'Sab': false,
        'Min': false,
      };

      final activeIds = <int>[];
      for (final entry in days.entries) {
        if (entry.value) {
          activeIds.add(kDayKeyToWeekday[entry.key]!);
        }
      }

      expect(activeIds, [DateTime.monday, DateTime.wednesday, DateTime.friday]);
      expect(activeIds, [1, 3, 5]);
    });
  });

  group('LocalNotificationService Timezone Calculation', () {
    late LocalNotificationService localService;

    setUp(() {
      tz.initializeTimeZones();
      localService = LocalNotificationService(autoConfigureTimezone: false);
    });

    test('nextInstanceOfWeekdayAndTime returns date with matching weekday strictly in future', () {
      final now = tz.TZDateTime.now(tz.local);
      for (int weekday = 1; weekday <= 7; weekday++) {
        final scheduled = localService.nextInstanceOfWeekdayAndTime(weekday, 20, 0);
        expect(scheduled.weekday, weekday);
        expect(scheduled.isAfter(now) || scheduled.isAtSameMomentAs(now), true);
        expect(scheduled.hour, 20);
        expect(scheduled.minute, 0);
      }
    });

    test('If time has already passed today, schedules exactly next week (7 days later)', () {
      final now = tz.TZDateTime.now(tz.local);
      final pastHour = now.hour > 0 ? now.hour - 1 : 0;
      const pastMinute = 0;

      if (now.hour > 0) {
        final scheduled = localService.nextInstanceOfWeekdayAndTime(
          now.weekday,
          pastHour,
          pastMinute,
        );
        expect(scheduled.weekday, now.weekday);
        expect(scheduled.isAfter(now), true);
        expect(scheduled.difference(now).inDays, greaterThanOrEqualTo(6));
      }
    });
  });

  group('RinariState & NotificationService Integration', () {
    late MockNotificationService mockNotifService;
    late PreferencesService prefsService;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefsService = PreferencesService();
      await prefsService.init();
      mockNotifService = MockNotificationService();
    });

    test('State initialization rehydrates reminder settings and schedules notifications', () async {
      final state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotifService,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );

      expect(mockNotifService.initializeCallCount, 0);
      expect(state.isReminderEnabled, true);

      await state.initialize();

      expect(mockNotifService.initializeCallCount, 1);
      expect(mockNotifService.scheduleCallCount, 1);
      expect(mockNotifService.scheduledIds.length, 7); // Default all 7 days active
      expect(mockNotifService.scheduledIds, [1, 2, 3, 4, 5, 6, 7]);
      expect(mockNotifService.lastScheduledTime, const TimeOfDay(hour: 20, minute: 0));
    });

    test('Disabling reminder cancels all scheduled RINARI notifications', () async {
      final state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotifService,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );
      await state.initialize();
      expect(mockNotifService.scheduledIds.length, 7);

      // Disable reminder
      await state.updateReminderSettings(
        isEnabled: false,
        time: const TimeOfDay(hour: 20, minute: 0),
        days: state.reminderDays,
      );

      expect(state.isReminderEnabled, false);
      expect(mockNotifService.cancelAllCallCount, 1);
      expect(mockNotifService.scheduledIds, isEmpty);
    });

    test('Updating reminder days and time reschedules with new parameters and stable IDs', () async {
      final state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotifService,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );
      await state.initialize();

      // Update to Mon, Wed, Fri at 21:30
      final updatedDays = {
        'Sen': true,
        'Sel': false,
        'Rab': true,
        'Kam': false,
        'Jum': true,
        'Sab': false,
        'Min': false,
      };

      await state.updateReminderSettings(
        isEnabled: true,
        time: const TimeOfDay(hour: 21, minute: 30),
        days: updatedDays,
      );

      expect(state.reminderTime, const TimeOfDay(hour: 21, minute: 30));
      expect(mockNotifService.lastScheduledTime, const TimeOfDay(hour: 21, minute: 30));
      expect(mockNotifService.scheduledIds, [1, 3, 5]);
      expect(await mockNotifService.getPendingNotificationIds(), [1, 3, 5]);
    });

    test('Language change automatically updates notification title & body in active language', () async {
      final state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotifService,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );
      await state.initialize();

      // Default language is Indonesian
      expect(mockNotifService.lastTitle, 'Jurnal Keuangan RINARI');
      expect(mockNotifService.lastBody, contains('belum dicatat hari ini'));

      // Change to English
      await state.setLanguage('English');
      // Wait microtask for async notification sync
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(mockNotifService.lastTitle, 'RINARI Money Journal');
      expect(mockNotifService.lastBody, contains('Any expenses or income not logged today'));
    });

    test('Permission query passes through to NotificationService', () async {
      final state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotifService,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );

      mockNotifService.permissionGranted = false;
      expect(await state.notificationService.hasPermission(), false);
      expect(await state.notificationService.requestPermission(), false);

      mockNotifService.permissionGranted = true;
      expect(await state.notificationService.hasPermission(), true);
      expect(await state.notificationService.requestPermission(), true);
    });

    test('resetAllData restores default reminder and reschedules cleanly', () async {
      final state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotifService,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );
      await state.initialize();

      // Disable first
      await state.updateReminderSettings(
        isEnabled: false,
        time: const TimeOfDay(hour: 12, minute: 0),
        days: {'Sen': false, 'Sel': false},
      );
      expect(state.isReminderEnabled, false);

      // Reset
      await state.resetAllData();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(state.isReminderEnabled, true);
      expect(state.reminderTime, const TimeOfDay(hour: 20, minute: 0));
      expect(mockNotifService.scheduledIds.length, 7);
    });
  });
}
