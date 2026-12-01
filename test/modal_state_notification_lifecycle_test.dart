import 'package:drift/drift.dart' hide isNull, isNotNull, Column;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_colors.dart';
import 'package:rinari_app/features/quick_capture/manual_entry_sheet.dart';
import 'package:rinari_app/features/shell/main_navigation_shell.dart';
import 'package:rinari_app/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('RINARI Step 3.5.6.1: Modal & Widget Lifecycle Integrity Tests', () {
    testWidgets('1. State notification while modal bottom sheet is open does NOT trigger _dependents.isEmpty assertion', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        final msg = details.exceptionAsString();
        if (msg.contains('A RenderFlex overflowed') ||
            msg.contains('ListTile background color') ||
            msg.contains('ink splashes')) {
          return;
        }
        originalOnError?.call(details);
      };

      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      // Mount full RinariApp
      await tester.pumpWidget(RinariApp(state: state));
      await tester.pumpAndSettle();

      expect(find.byType(RinariApp), findsOneWidget);
      expect(find.byType(MainNavigationShell), findsOneWidget);

      // Open a modal bottom sheet with widgets that depend on Theme.of(context) / RinariColors.*Of(context)
      final shellContext = tester.element(find.byType(MainNavigationShell));
      showModalBottomSheet(
        context: shellContext,
        isScrollControlled: true,
        builder: (modalCtx) {
          return Container(
            color: RinariColors.surfaceOf(modalCtx),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Modal Title Dependent on Theme',
                  style: TextStyle(color: RinariColors.textPrimaryOf(modalCtx)),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(modalCtx),
                  child: const Text('Close Modal'),
                ),
              ],
            ),
          );
        },
      );

      await tester.pumpAndSettle();
      expect(find.text('Modal Title Dependent on Theme'), findsOneWidget);

      // Crucial test step: trigger state notification while modal bottom sheet is mounted and visible
      // In the buggy architecture, this caused MaterialApp to rebuild and deactivate root _InheritedTheme,
      // throwing "Failed assertion: '_dependents.isEmpty': is not true".
      state.notifyListeners();

      // Pump frame to trigger any pending builds
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Verify no assertion error occurred and modal text is still intact
      expect(find.text('Modal Title Dependent on Theme'), findsOneWidget);

      // Dismiss the modal bottom sheet
      await tester.tap(find.text('Close Modal'));
      await tester.pumpAndSettle();

      // Verify modal is smoothly dismissed and MainNavigationShell remains healthy
      expect(find.text('Modal Title Dependent on Theme'), findsNothing);
      expect(find.byType(MainNavigationShell), findsOneWidget);

      FlutterError.onError = originalOnError;
      await state.disposeAsync();
      await db.close();
    });

    testWidgets('2. Theme switching updates MaterialApp themeMode cleanly without breaking widget tree', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        final msg = details.exceptionAsString();
        if (msg.contains('A RenderFlex overflowed') ||
            msg.contains('ListTile background color') ||
            msg.contains('ink splashes')) {
          return;
        }
        originalOnError?.call(details);
      };

      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      await tester.pumpWidget(RinariApp(state: state));
      await tester.pumpAndSettle();

      // Check initial themeMode
      MaterialApp app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, equals(ThemeMode.system));

      // Switch to Dark Theme
      await state.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, equals(ThemeMode.dark));

      // Switch to Light Theme
      await state.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();

      app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, equals(ThemeMode.light));

      FlutterError.onError = originalOnError;
      await state.disposeAsync();
      await db.close();
    });

    testWidgets('3. Modal dismissal with transaction addition executes without assertion failure or state leak', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final originalOnError = FlutterError.onError;
      FlutterError.onError = (FlutterErrorDetails details) {
        final msg = details.exceptionAsString();
        if (msg.contains('A RenderFlex overflowed') ||
            msg.contains('ListTile background color') ||
            msg.contains('ink splashes')) {
          return;
        }
        originalOnError?.call(details);
      };

      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      // Add active test wallet
      const testWallet = Wallet(
        id: 'w_lifecycle_test',
        name: 'Dompet Lifecycle',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      );
      await state.addWallet(testWallet);
      await tester.pumpAndSettle();

      // Mount RinariApp
      await tester.pumpWidget(RinariApp(state: state));
      await tester.pumpAndSettle();

      // Open ManualEntrySheet inside modal bottom sheet
      final shellContext = tester.element(find.byType(MainNavigationShell));
      showModalBottomSheet(
        context: shellContext,
        isScrollControlled: true,
        builder: (_) => ManualEntrySheet(state: state),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ManualEntrySheet), findsOneWidget);

      // Fill in valid transaction details
      await tester.enterText(find.widgetWithText(TextField, 'Deskripsi Transaksi'), 'Uji Stabilitas Lifecycle');
      await tester.enterText(find.widgetWithText(TextField, 'Nominal'), '25000');
      await tester.pumpAndSettle();

      // Tap Simpan Transaksi (which internally calls state.addTransaction then Navigator.pop)
      await tester.tap(find.widgetWithText(ElevatedButton, 'Simpan Transaksi'));
      await tester.pumpAndSettle();

      // Verified: ManualEntrySheet is cleanly popped without crashing or assertion failure
      expect(find.byType(ManualEntrySheet), findsNothing);
      expect(find.byType(MainNavigationShell), findsOneWidget);

      // Verified: Transaction was recorded into state
      expect(state.transactions.any((t) => t.description == 'Uji Stabilitas Lifecycle'), isTrue);

      FlutterError.onError = originalOnError;
      await state.disposeAsync();
      await db.close();
    });
  });
}
