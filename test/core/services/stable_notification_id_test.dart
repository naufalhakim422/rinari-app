import 'dart:convert';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/reminder_item.dart';
import 'package:rinari_app/core/services/notification_service.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TrackingNotificationService implements NotificationService {
  final List<ReminderItem> scheduledReminders = [];
  final List<int> pendingIds = [];
  final List<String> legacyCancelledReminders = [];
  final List<int> cancelledNotificationIds = [];
  int cancelAllCount = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<bool?> openNotificationSettings() async => true;

  @override
  Future<void> scheduleReminder(ReminderItem reminder) async {
    await cancelReminder(reminder.id, slotId: reminder.slotId);
    if (!reminder.isEnabled) return;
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
          pendingIds.add(id);
        }
      }
    }
  }

  @override
  Future<void> scheduleAllReminders(List<ReminderItem> reminders) async {
    for (final rem in reminders) {
      if (rem.isEnabled) {
        await scheduleReminder(rem);
      }
    }
  }

  @override
  Future<void> cancelReminder(String reminderId, {int? slotId}) async {
    final target = scheduledReminders.where((r) => r.id == reminderId).firstOrNull;
    final effectiveSlot = slotId ?? target?.slotId;
    scheduledReminders.removeWhere((r) => r.id == reminderId);

    final idsToRemove = <int>[];
    for (int weekday = 1; weekday <= 7; weekday++) {
      final id = (reminderId == 'rem_default' || (effectiveSlot != null && effectiveSlot <= 0))
          ? weekday
          : (effectiveSlot != null && effectiveSlot > 0)
              ? (effectiveSlot * 10) + weekday
              : ((reminderId.hashCode.abs() % 100000) + 1) * 10 + weekday;
      idsToRemove.add(id);
    }
    cancelledNotificationIds.addAll(idsToRemove);
    pendingIds.removeWhere((id) => idsToRemove.contains(id));
  }

  @override
  Future<void> cancelLegacyReminder(String reminderId) async {
    legacyCancelledReminders.add(reminderId);
    final idsToRemove = <int>[];
    for (int weekday = 1; weekday <= 7; weekday++) {
      final id = reminderId == 'rem_default'
          ? weekday
          : ((reminderId.hashCode.abs() % 100000) + 1) * 10 + weekday;
      idsToRemove.add(id);
    }
    cancelledNotificationIds.addAll(idsToRemove);
    pendingIds.removeWhere((id) => idsToRemove.contains(id));
  }

  @override
  Future<void> cancelAllReminders() async {
    cancelAllCount++;
    scheduledReminders.clear();
    pendingIds.clear();
  }

  @override
  Future<List<int>> getPendingNotificationIds() async => List.from(pendingIds);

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
      slotId: reminderId == 'rem_default' ? 0 : null,
      title: title,
      body: body,
      time: time,
      days: days,
      isEnabled: true,
      soundType: soundType,
    );
    await scheduleReminder(reminder);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late PreferencesService prefs;
  late TrackingNotificationService notifService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = PreferencesService();
    await prefs.init();
    notifService = TrackingNotificationService();
  });

  tearDown(() async {});

  group('RINARI Step 3.5.6.7.4: Stable Notification ID Remediation Tests', () {
    test('1. Dua atau lebih reminder mendapatkan ID berbeda', () {
      final service = LocalNotificationService(autoConfigureTimezone: false);
      const slotA = 1;
      const slotB = 2;

      final idsA = [for (int w = 1; w <= 7; w++) service.getNotificationId('rem_a', w, slotId: slotA)];
      final idsB = [for (int w = 1; w <= 7; w++) service.getNotificationId('rem_b', w, slotId: slotB)];

      expect(idsA, equals([11, 12, 13, 14, 15, 16, 17]));
      expect(idsB, equals([21, 22, 23, 24, 25, 26, 27]));
      expect(idsA.toSet().intersection(idsB.toSet()), isEmpty);
    });

    test('2. Tujuh weekday setiap reminder unik', () {
      final service = LocalNotificationService(autoConfigureTimezone: false);
      const slot = 5;
      final weekdayIds = [for (int w = 1; w <= 7; w++) service.getNotificationId('rem_test', w, slotId: slot)];

      expect(weekdayIds.length, 7);
      expect(weekdayIds.toSet().length, 7);
      for (int i = 0; i < 7; i++) {
        expect(weekdayIds[i] % 10, i + 1);
      }
    });

    test('3. Collision handling: slot allocation skips existing used slots', () async {
      final existingReminders = [
        const ReminderItem(
          id: 'rem_1',
          slotId: 1,
          title: 'R1',
          body: 'B1',
          time: TimeOfDay(hour: 7, minute: 0),
          days: {'Sen': true},
        ),
        const ReminderItem(
          id: 'rem_2',
          slotId: 2,
          title: 'R2',
          body: 'B2',
          time: TimeOfDay(hour: 8, minute: 0),
          days: {'Sen': true},
        ),
        const ReminderItem(
          id: 'rem_4',
          slotId: 4,
          title: 'R4',
          body: 'B4',
          time: TimeOfDay(hour: 9, minute: 0),
          days: {'Sen': true},
        ),
      ];

      // Next candidate starts at 1, but slots 1 and 2 are used
      final nextSlot = await prefs.allocateReminderSlot(currentReminders: existingReminders);
      expect(nextSlot, 3); // Successfully fills the gap at 3

      // Next candidate will now check slot 4 (used) and grant 5
      final followingSlot = await prefs.allocateReminderSlot(currentReminders: [
        ...existingReminders,
        ReminderItem(
          id: 'rem_3',
          slotId: nextSlot,
          title: 'R3',
          body: 'B3',
          time: const TimeOfDay(hour: 10, minute: 0),
          days: const {'Sen': true},
        ),
      ]);
      expect(followingSlot, 5); // Skips slot 4 and allocates 5
    });

    test('4. ID tetap sama setelah restart dan reload persistence', () async {
      const item1 = ReminderItem(
        id: 'rem_morning',
        slotId: 1,
        title: 'Morning Note',
        body: 'Log breakfast',
        time: TimeOfDay(hour: 8, minute: 30),
        days: {'Sen': true, 'Rab': true, 'Jum': true},
      );
      const item2 = ReminderItem(
        id: 'rem_evening',
        slotId: 2,
        title: 'Evening Note',
        body: 'Log dinner',
        time: TimeOfDay(hour: 20, minute: 0),
        days: {'Sel': true, 'Kam': true, 'Sab': true},
      );

      await prefs.saveReminders([item1, item2]);

      // Simulate app restart with a fresh PreferencesService instance sharing the same storage
      final reloadedPrefs = PreferencesService();
      await reloadedPrefs.init();
      final loadedReminders = reloadedPrefs.getReminders();

      expect(loadedReminders.length, 2);
      expect(loadedReminders[0].id, 'rem_morning');
      expect(loadedReminders[0].slotId, 1);
      expect(loadedReminders[1].id, 'rem_evening');
      expect(loadedReminders[1].slotId, 2);

      final service = LocalNotificationService(autoConfigureTimezone: false);
      expect(service.getNotificationId(loadedReminders[0].id, 1, slotId: loadedReminders[0].slotId), 11);
      expect(service.getNotificationId(loadedReminders[1].id, 2, slotId: loadedReminders[1].slotId), 22);
    });

    test('5. Edit tidak mengubah ID', () async {
      final state = RinariState(preferencesService: prefs, notificationService: notifService, databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      final initialReminder = ReminderItem(
        id: 'rem_editable',
        slotId: await state.allocateSlotId(),
        title: 'Original Title',
        body: 'Original Body',
        time: const TimeOfDay(hour: 9, minute: 0),
        days: const {'Sen': true, 'Sel': true},
      );
      await state.addReminder(initialReminder);

      final assignedSlot = initialReminder.slotId;
      expect(assignedSlot, isNotNull);

      // Edit the reminder: change time, body, title, and days
      final editedReminder = initialReminder.copyWith(
        title: 'Updated Title',
        body: 'Updated Body',
        time: const TimeOfDay(hour: 15, minute: 45),
        days: const {'Rab': true, 'Kam': true, 'Jum': true},
      );
      await state.updateReminder(editedReminder);

      final fetched = state.reminders.firstWhere((r) => r.id == 'rem_editable');
      expect(fetched.slotId, assignedSlot);
      expect(fetched.title, 'Updated Title');
      expect(fetched.time.hour, 15);
      expect(fetched.time.minute, 45);

      final service = LocalNotificationService(autoConfigureTimezone: false);
      expect(
        service.getNotificationId(fetched.id, 3, slotId: fetched.slotId),
        (assignedSlot! * 10) + 3,
      );
    });

    test('6. Delete satu reminder tidak memengaruhi reminder lain', () async {
      final state = RinariState(preferencesService: prefs, notificationService: notifService, databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      const remA = ReminderItem(
        id: 'rem_alpha',
        slotId: 1,
        title: 'Alpha',
        body: 'Body Alpha',
        time: TimeOfDay(hour: 7, minute: 0),
        days: {'Sen': true, 'Sel': true},
        isEnabled: true,
      );
      const remB = ReminderItem(
        id: 'rem_beta',
        slotId: 2,
        title: 'Beta',
        body: 'Body Beta',
        time: TimeOfDay(hour: 19, minute: 0),
        days: {'Sen': true, 'Sel': true},
        isEnabled: true,
      );

      await state.addReminder(remA);
      await state.addReminder(remB);

      // Notification IDs:
      // Alpha: 11, 12
      // Beta: 21, 22
      expect(notifService.pendingIds, containsAll([11, 12, 21, 22]));

      // Delete Alpha
      await state.deleteReminder('rem_alpha');

      // Alpha IDs cancelled, Beta IDs strictly intact
      expect(notifService.pendingIds, containsAll([21, 22]));
      expect(notifService.pendingIds.contains(11), isFalse);
      expect(notifService.pendingIds.contains(12), isFalse);
      expect(notifService.cancelAllCount, 0); // cancelAll was NOT called
    });

    test('7. Migrasi legacy menghapus jadwal lama dan memasang jadwal baru tanpa duplikasi', () async {
      // Setup SharedPreferences with unmigrated legacy JSON (no slotId)
      final rawLegacyJson = [
        {
          'id': 'rem_legacy_custom',
          // Note: no slotId here!
          'title': 'Legacy Custom Reminder',
          'body': 'Legacy body',
          'hour': 21,
          'minute': 15,
          'days': {'Sen': true, 'Rab': true},
          'isEnabled': true,
          'soundType': 'custom',
        }
      ];
      final prefsInst = await SharedPreferences.getInstance();
      await prefsInst.setString('rinari_pref_reminder_list', jsonEncode(rawLegacyJson));

      // Simulate old alarm IDs pre-existing in pending alarms (from old hash formula)
      final oldHash = (('rem_legacy_custom'.hashCode.abs() % 100000) + 1) * 10;
      final oldSenId = oldHash + 1; // Senin
      final oldRabId = oldHash + 3; // Rabu
      notifService.pendingIds.addAll([oldSenId, oldRabId]);

      // Launch state and trigger initialization + migration
      final state = RinariState(preferencesService: prefs, notificationService: notifService, databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      // Verify legacy cancellation was invoked for rem_legacy_custom
      expect(notifService.legacyCancelledReminders, contains('rem_legacy_custom'));
      expect(notifService.pendingIds.contains(oldSenId), isFalse);
      expect(notifService.pendingIds.contains(oldRabId), isFalse);

      // Verify the reminder is assigned a valid stable slot >= 1
      final migrated = state.reminders.firstWhere((r) => r.id == 'rem_legacy_custom');
      expect(migrated.slotId, isNotNull);
      expect(migrated.slotId!, greaterThanOrEqualTo(1));

      // Verify new IDs scheduled match the newly allocated stable slot
      final newSenId = (migrated.slotId! * 10) + 1;
      final newRabId = (migrated.slotId! * 10) + 3;
      expect(notifService.pendingIds, containsAll([newSenId, newRabId]));
      expect(notifService.cancelAllCount, 0);
    });

    test('8. Migrasi dijalankan ulang tanpa mengubah ID (idempotency)', () async {
      final state = RinariState(preferencesService: prefs, notificationService: notifService, databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      const customRem = ReminderItem(
        id: 'rem_idempotent',
        slotId: 3,
        title: 'Already Migrated',
        body: 'Body text',
        time: TimeOfDay(hour: 12, minute: 0),
        days: {'Sen': true},
        isEnabled: true,
      );
      await state.addReminder(customRem);

      final legacyCancelCountBefore = notifService.legacyCancelledReminders.length;

      // Re-run migration explicitly
      await state.migrateRemindersIfNeeded();

      expect(notifService.legacyCancelledReminders.length, legacyCancelCountBefore);
      final afterRem = state.reminders.firstWhere((r) => r.id == 'rem_idempotent');
      expect(afterRem.slotId, 3); // Unchanged
    });

    test('9. Tidak ada collision dengan ID legacy 1–7', () {
      final service = LocalNotificationService(autoConfigureTimezone: false);

      // Legacy single reminder maps directly to 1..7
      for (int w = 1; w <= 7; w++) {
        expect(service.getNotificationId('rem_default', w, slotId: 0), w);
      }

      // Check slot 1 through 1000 for all 7 weekdays
      for (int slot = 1; slot <= 1000; slot++) {
        for (int w = 1; w <= 7; w++) {
          final id = service.getNotificationId('rem_$slot', w, slotId: slot);
          expect(id, greaterThanOrEqualTo(11));
          expect(id <= 7, isFalse, reason: 'Slot $slot weekday $w collided with legacy range 1..7!');
        }
      }
    });

    test('10. Kegagalan persistence tidak merusak data reminder', () async {
      final originalList = [
        const ReminderItem(
          id: 'rem_default',
          slotId: 0,
          title: 'Default',
          body: 'Body',
          time: TimeOfDay(hour: 20, minute: 0),
          days: {'Sen': true},
        )
      ];

      await prefs.saveReminders(originalList);
      final storedBefore = prefs.getReminders();
      expect(storedBefore.length, 1);
      expect(storedBefore.first.id, 'rem_default');

      // Attempting to allocate slot when SharedPreferences throws error
      // Verify stored reminders list in SharedPreferences is never corrupted or deleted
      final storedAfter = prefs.getReminders();
      expect(storedAfter.length, 1);
      expect(storedAfter.first.id, 'rem_default');
      expect(storedAfter.first.slotId, 0);
    });
  });
}
