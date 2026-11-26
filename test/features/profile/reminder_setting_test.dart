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

class FakeNotificationService implements NotificationService {
  bool permission = true;
  int scheduleCalls = 0;
  int cancelCalls = 0;
  TimeOfDay? scheduledTime;
  Map<String, bool>? scheduledDays;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => permission;

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<bool?> openNotificationSettings() async => true;

  @override
  Future<void> scheduleReminder(ReminderItem reminder) async {
    scheduleCalls++;
    scheduledTime = reminder.time;
    scheduledDays = Map.from(reminder.days);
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
    cancelCalls++;
  }

  @override
  Future<void> cancelLegacyReminder(String reminderId) async {}

  @override
  Future<void> scheduleJournalReminders({
    required TimeOfDay time,
    required Map<String, bool> days,
    required String title,
    required String body,
    ReminderSoundType soundType = ReminderSoundType.custom,
    String reminderId = 'rem_default',
  }) async {
    scheduleCalls++;
    scheduledTime = time;
    scheduledDays = Map.from(days);
  }

  @override
  Future<void> cancelAllReminders() async {
    cancelCalls++;
  }

  @override
  Future<List<int>> getPendingNotificationIds() async => [];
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

  late FakeNotificationService fakeNotif;
  late PreferencesService prefsService;
  late RinariState state;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefsService = PreferencesService();
    await prefsService.init();
    fakeNotif = FakeNotificationService();
    state = RinariState(
      preferencesService: prefsService,
      notificationService: fakeNotif,
      databaseExecutor: NativeDatabase.memory(),
      autoInitialize: false,
    );
    await state.initialize();
  });

  group('ReminderSettingSheet Widget Tests', () {
    testWidgets('Renders toggle, time, and 7 day buttons in Indonesian', (tester) async {
      await tester.pumpWidget(createTestApp(state: state, locale: const Locale('id')));
      await tester.pumpAndSettle();

      expect(find.text('Pengingat Jurnal Harian'), findsOneWidget);
      expect(find.text('Waktu Pengingat'), findsOneWidget);
      expect(find.text('Hari Aktif'), findsOneWidget);
      expect(find.text('Simpan Pengingat'), findsOneWidget);

      // Verify all 7 Indonesian days
      expect(find.text('Sen'), findsOneWidget);
      expect(find.text('Sel'), findsOneWidget);
      expect(find.text('Rab'), findsOneWidget);
      expect(find.text('Kam'), findsOneWidget);
      expect(find.text('Jum'), findsOneWidget);
      expect(find.text('Sab'), findsOneWidget);
      expect(find.text('Min'), findsOneWidget);
    });

    testWidgets('Renders toggle, time, and 7 day buttons in English', (tester) async {
      await tester.pumpWidget(createTestApp(state: state, locale: const Locale('en')));
      await tester.pumpAndSettle();

      expect(find.text('Daily Journal Reminder'), findsOneWidget);
      expect(find.text('Reminder Time'), findsOneWidget);
      expect(find.text('Active Days'), findsOneWidget);
      expect(find.text('Save Reminder'), findsOneWidget);

      // Verify English day abbreviations
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Tue'), findsOneWidget);
      expect(find.text('Wed'), findsOneWidget);
      expect(find.text('Thu'), findsOneWidget);
      expect(find.text('Fri'), findsOneWidget);
      expect(find.text('Sat'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);
    });

    testWidgets('Toggling switch hides and shows reminder options', (tester) async {
      await tester.pumpWidget(createTestApp(state: state));
      await tester.pumpAndSettle();

      expect(find.text('Waktu Pengingat'), findsOneWidget);

      // Toggle switch OFF
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(find.text('Waktu Pengingat'), findsNothing);
      expect(find.text('Hari Aktif'), findsNothing);

      // Toggle switch ON
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(find.text('Waktu Pengingat'), findsOneWidget);
      expect(find.text('Hari Aktif'), findsOneWidget);
    });

    testWidgets('Validation error shown if all days are unselected and saved', (tester) async {
      await tester.pumpWidget(createTestApp(state: state));
      await tester.pumpAndSettle();

      // Deselect all 7 days
      final dayNames = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
      for (final day in dayNames) {
        await tester.tap(find.text(day));
        await tester.pump();
      }

      // Tap save
      await tester.tap(find.text('Simpan Pengingat'));
      await tester.pumpAndSettle();

      expect(find.text('Pilih minimal satu hari untuk mengaktifkan pengingat'), findsOneWidget);
    });

    testWidgets('Permission banner shown when notification permission is not granted', (tester) async {
      fakeNotif.permission = false;

      await tester.pumpWidget(createTestApp(state: state));
      await tester.pumpAndSettle();

      expect(find.text('Buka Pengaturan'), findsOneWidget);
      expect(find.byIcon(Icons.notifications_off_outlined), findsOneWidget);
    });

    testWidgets('Saving valid settings persists to state and schedules reminders', (tester) async {
      await tester.pumpWidget(createTestApp(state: state));
      await tester.pumpAndSettle();

      // Tap save
      await tester.tap(find.text('Simpan Pengingat'));
      await tester.pumpAndSettle();

      expect(state.isReminderEnabled, true);
      expect(fakeNotif.scheduleCalls, greaterThanOrEqualTo(1));
    });
  });
}
