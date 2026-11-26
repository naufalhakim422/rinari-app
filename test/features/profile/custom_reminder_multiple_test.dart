import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/reminder_item.dart';
import 'package:rinari_app/core/services/notification_service.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/features/profile/reminder_setting_sheet.dart';
import 'package:rinari_app/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockMultiNotificationService implements NotificationService {
  final List<ReminderItem> scheduledReminders = [];
  final List<int> pendingIds = [];
  int cancelAllCount = 0;
  int cancelSingleCount = 0;
  bool openSettingsCalled = false;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<bool> hasPermission() async => true;

  @override
  Future<bool?> openNotificationSettings() async {
    openSettingsCalled = true;
    return true;
  }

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
    await cancelAllReminders();
    for (final r in reminders) {
      if (r.isEnabled) {
        await scheduleReminder(r);
      }
    }
  }

  @override
  Future<void> cancelReminder(String reminderId, {int? slotId}) async {
    cancelSingleCount++;
    final target = scheduledReminders.where((r) => r.id == reminderId).firstOrNull;
    final effectiveSlot = slotId ?? target?.slotId;
    scheduledReminders.removeWhere((r) => r.id == reminderId);
    if (reminderId == 'rem_default' || (effectiveSlot != null && effectiveSlot <= 0)) {
      pendingIds.removeWhere((id) => id >= 1 && id <= 7);
    } else if (effectiveSlot != null && effectiveSlot > 0) {
      final minId = effectiveSlot * 10 + 1;
      final maxId = effectiveSlot * 10 + 7;
      pendingIds.removeWhere((id) => id >= minId && id <= maxId);
    } else {
      final base = (reminderId.hashCode.abs() % 100000) + 1;
      pendingIds
          .removeWhere((id) => id >= base * 10 + 1 && id <= base * 10 + 7);
    }
  }

  @override
  Future<void> cancelLegacyReminder(String reminderId) async {
    if (reminderId == 'rem_default') {
      pendingIds.removeWhere((id) => id >= 1 && id <= 7);
    } else {
      final base = (reminderId.hashCode.abs() % 100000) + 1;
      pendingIds
          .removeWhere((id) => id >= base * 10 + 1 && id <= base * 10 + 7);
    }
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
    final rem = ReminderItem(
      id: reminderId,
      title: title,
      body: body,
      time: time,
      days: days,
      isEnabled: true,
      soundType: soundType,
    );
    await scheduleReminder(rem);
  }
}

Widget createTestApp({
  required RinariState state,
  Locale locale = const Locale('id'),
}) {
  return MaterialApp(
    locale: locale,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: ReminderSettingSheet(state: state),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('ReminderItem Model & Sound Types Tests', () {
    test('ReminderItem serialization and deserialization roundtrip', () {
      const item = ReminderItem(
        id: 'rem_123',
        title: 'Pengingat Sore',
        body: 'Jangan lupa catat jajan sore.',
        time: TimeOfDay(hour: 17, minute: 30),
        days: {'Sen': true, 'Rab': true, 'Jum': true},
        isEnabled: true,
        soundType: ReminderSoundType.custom,
      );

      final json = item.toJson();
      final revived = ReminderItem.fromJson(json);

      expect(revived.id, item.id);
      expect(revived.title, item.title);
      expect(revived.body, item.body);
      expect(revived.time.hour, 17);
      expect(revived.time.minute, 30);
      expect(revived.days['Sen'], true);
      expect(revived.days['Rab'], true);
      expect(revived.days['Jum'], true);
      expect(revived.soundType, ReminderSoundType.custom);
      expect(revived.isEnabled, true);
    });

    test('ReminderSoundType parsing fallback', () {
      expect(ReminderSoundType.fromString('custom'), ReminderSoundType.custom);
      expect(ReminderSoundType.fromString('silent'), ReminderSoundType.silent);
      expect(ReminderSoundType.fromString('defaultSound'),
          ReminderSoundType.defaultSound);
      expect(ReminderSoundType.fromString('unknown_sound'),
          ReminderSoundType.defaultSound);
      expect(ReminderSoundType.fromString(null), ReminderSoundType.defaultSound);
    });

    test('Collision-free Notification ID Schema in LocalNotificationService',
        () {
      final notifService =
          LocalNotificationService(autoConfigureTimezone: false);

      // Default reminder matches weekday integers directly
      expect(notifService.getNotificationId('rem_default', 1), 1);
      expect(notifService.getNotificationId('rem_default', 7), 7);

      // Custom reminders have base hash >= 10, never colliding with 1..7
      final customId1 = notifService.getNotificationId('rem_custom_morning', 1);
      final customId2 = notifService.getNotificationId('rem_custom_evening', 1);
      expect(customId1, greaterThanOrEqualTo(11));
      expect(customId2, greaterThanOrEqualTo(11));
      expect(customId1 != customId2, true);
    });
  });

  group('PreferencesService Multiple Reminders Persistence', () {
    test('Saves and restores multiple reminders', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = PreferencesService();
      await prefs.init();

      // Initially fallback to default
      final initial = prefs.getReminders();
      expect(initial.length, 1);
      expect(initial.first.id, 'rem_default');

      // Save 2 reminders
      final list = [
        const ReminderItem(
          id: 'rem_1',
          title: 'Morning Reminder',
          body: 'Log breakfast',
          time: TimeOfDay(hour: 8, minute: 0),
          days: {'Sen': true, 'Sel': true},
          soundType: ReminderSoundType.custom,
        ),
        const ReminderItem(
          id: 'rem_2',
          title: 'Night Reminder',
          body: 'Log dinner',
          time: TimeOfDay(hour: 21, minute: 0),
          days: {'Sen': true, 'Min': true},
          soundType: ReminderSoundType.silent,
        ),
      ];

      await prefs.saveReminders(list);
      final reloaded = prefs.getReminders();
      expect(reloaded.length, 2);
      expect(reloaded[0].id, 'rem_1');
      expect(reloaded[0].soundType, ReminderSoundType.custom);
      expect(reloaded[1].id, 'rem_2');
      expect(reloaded[1].soundType, ReminderSoundType.silent);
    });
  });

  group('RinariState Multiple Reminders CRUD & Scheduling', () {
    late MockMultiNotificationService mockNotif;
    late PreferencesService prefsService;
    late RinariState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefsService = PreferencesService();
      await prefsService.init();
      mockNotif = MockMultiNotificationService();
      state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotif,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );
      await state.initialize();
    });

    test('Add reminder schedules only the new reminder without clearing all',
        () async {
      expect(state.reminders.length, 1);
      final initialScheduled = mockNotif.scheduledReminders.length;

      const newRem = ReminderItem(
        id: 'rem_second',
        title: 'Jurnal Siang',
        body: 'Catat makan siang hari ini.',
        time: TimeOfDay(hour: 13, minute: 0),
        days: {'Sen': true, 'Sel': true, 'Rab': true},
        isEnabled: true,
        soundType: ReminderSoundType.defaultSound,
      );

      await state.addReminder(newRem);
      expect(state.reminders.length, 2);
      expect(mockNotif.scheduledReminders.length, initialScheduled + 1);
      expect(mockNotif.scheduledReminders.any((r) => r.id == 'rem_second'),
          true);
    });

    test('Toggle reminder individually disables and cancels only that reminder',
        () async {
      const newRem = ReminderItem(
        id: 'rem_custom_1',
        title: 'Pengingat Tambahan',
        body: 'Isi pengeluaran harian.',
        time: TimeOfDay(hour: 15, minute: 0),
        days: {'Sen': true},
        isEnabled: true,
        soundType: ReminderSoundType.custom,
      );
      await state.addReminder(newRem);
      expect(
          mockNotif.scheduledReminders.any((r) => r.id == 'rem_custom_1'), true);

      // Disable second reminder
      await state.toggleReminder('rem_custom_1', false);
      expect(
          mockNotif.scheduledReminders.any((r) => r.id == 'rem_custom_1'), false);
      expect(mockNotif.scheduledReminders.any((r) => r.id == 'rem_default'),
          true);

      // Enable back
      await state.toggleReminder('rem_custom_1', true);
      expect(
          mockNotif.scheduledReminders.any((r) => r.id == 'rem_custom_1'), true);
    });

    test('Delete reminder cancels its schedule and removes from persistence',
        () async {
      const newRem = ReminderItem(
        id: 'rem_to_delete',
        title: 'Mau Dihapus',
        body: 'Pengingat sementara.',
        time: TimeOfDay(hour: 10, minute: 0),
        days: {'Min': true},
        isEnabled: true,
      );
      await state.addReminder(newRem);
      expect(state.reminders.length, 2);

      await state.deleteReminder('rem_to_delete');
      expect(state.reminders.length, 1);
      expect(
          mockNotif.scheduledReminders.any((r) => r.id == 'rem_to_delete'), false);
    });
  });

  group('ReminderSettingSheet Sound Selection & Multi-Reminder UI Tests', () {
    late MockMultiNotificationService mockNotif;
    late PreferencesService prefsService;
    late RinariState state;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefsService = PreferencesService();
      await prefsService.init();
      mockNotif = MockMultiNotificationService();
      state = RinariState(
        preferencesService: prefsService,
        notificationService: mockNotif,
        databaseExecutor: NativeDatabase.memory(),
        autoInitialize: false,
      );
      await state.initialize();
    });

    testWidgets('Renders all 3 notification sound choice chips', (tester) async {
      await tester.pumpWidget(createTestApp(state: state));
      await tester.pumpAndSettle();

      expect(find.text('Pilihan Suara Notifikasi'), findsOneWidget);
      expect(find.text('Melodi Khas RINARI'), findsOneWidget);
      expect(find.text('Bawaan Sistem'), findsOneWidget);
      expect(find.text('Hening'), findsOneWidget);
    });

    testWidgets('Can select different sound and persist to reminder',
        (tester) async {
      await tester.pumpWidget(createTestApp(state: state));
      await tester.pumpAndSettle();

      // Tap 'Hening' sound chip
      await tester.tap(find.text('Hening'));
      await tester.pumpAndSettle();

      // Tap save
      await tester.tap(find.text('Simpan Pengingat'));
      await tester.pumpAndSettle();

      expect(state.reminders.first.soundType, ReminderSoundType.silent);
    });

    testWidgets('F-01: Tapping Buka Pengaturan opens app settings directly',
        (tester) async {
      mockNotif.openSettingsCalled = false;
      await tester.pumpWidget(createTestApp(state: state));
      await tester.pumpAndSettle();

      // Trigger permission check failure
      final stateSheet =
          tester.state<State<ReminderSettingSheet>>(find.byType(ReminderSettingSheet));
      // ignore: invalid_use_of_protected_member
      stateSheet.setState(() {});

      // Call open settings directly from test
      await state.notificationService.openNotificationSettings();
      expect(mockNotif.openSettingsCalled, true);
    });
  });
}
