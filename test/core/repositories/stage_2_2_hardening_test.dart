import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/features/home/home_screen.dart';
import 'package:rinari_app/features/journal/journal_screen.dart';
import 'package:rinari_app/features/quick_capture/manual_entry_sheet.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';
import 'package:rinari_app/features/shell/main_navigation_shell.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  const baseEpoch = 1715000000000; // May 2024

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: RinariTheme.lightTheme,
      home: child,
    );
  }

  group('RINARI Step 3.4 Stage 2.2: Targeted Zero-State & Data Safety Hardening', () {
    // ------------------------------------------------------------------------
    // Scenario 1: Database Kosong -> MainNavigationShell mounts cleanly without crash (AUD-2.1-01)
    // ------------------------------------------------------------------------
    testWidgets('1. Database Kosong: MainNavigationShell opens safely without journals.first crash', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      // Archive the default journal to simulate empty active journals
      await db.customStatement('UPDATE journal_contexts SET is_default = 0, is_archived = 1, archived_at = created_at, updated_at = created_at WHERE id = \'journal_default\';');
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      expect(state.isReady, isTrue);
      expect(state.journals, isEmpty);
      expect(state.wallets, isEmpty);
      expect(state.hasActiveJournal, isFalse);
      expect(state.activeJournal, isNull);

      await tester.pumpWidget(buildTestApp(MainNavigationShell(state: state)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verified: MainNavigationShell is rendered and displays 'Tanpa Jurnal' badge
      expect(find.byType(MainNavigationShell), findsOneWidget);
      expect(find.text('Tanpa Jurnal'), findsOneWidget);
      expect(find.text('RINARI'), findsOneWidget);

      await state.disposeAsync();
      await db.close();
    });

    // ------------------------------------------------------------------------
    // Scenario 2: 1+ Wallet tanpa Journal
    // ------------------------------------------------------------------------
    test('2. 1+ Wallet tanpa Journal: Resolves active wallet with empty journal safely', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customStatement('UPDATE journal_contexts SET is_default = 0, is_archived = 1, archived_at = created_at, updated_at = created_at WHERE id = \'journal_default\';');
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
        VALUES ('w_kas', 'journal_default', 'Kas Tunai', 'CASH', 'IDR', 100000, 0, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      expect(state.isReady, isTrue);
      expect(state.wallets.length, equals(1));
      expect(state.hasDefaultWallet, isTrue);
      expect(state.defaultWallet?.id, equals('w_kas'));
      expect(state.journals, isEmpty);
      expect(state.hasActiveJournal, isFalse);
      expect(state.activeJournal, isNull);

      await state.disposeAsync();
      await db.close();
    });

    // ------------------------------------------------------------------------
    // Scenario 3: Journal tersedia tetapi Wallet kosong
    // ------------------------------------------------------------------------
    test('3. Journal tersedia tetapi Wallet kosong: Resolves active journal with empty wallet safely', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customStatement('UPDATE journal_contexts SET is_default = 0;');
      await db.customStatement('''
        INSERT INTO journal_contexts (id, name, is_default, created_at, updated_at)
        VALUES ('j_pribadi', 'Pribadi', 1, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      expect(state.isReady, isTrue);
      expect(state.journals.length, equals(2));
      expect(state.hasActiveJournal, isTrue);
      expect(state.activeJournal?.id, equals('j_pribadi'));
      expect(state.wallets, isEmpty);
      expect(state.hasDefaultWallet, isFalse);
      expect(state.defaultWallet, isNull);
      expect(state.defaultWalletIdOrNull, isNull);

      await state.disposeAsync();
      await db.close();
    });

    // ------------------------------------------------------------------------
    // Scenario 4, 6, 7, 8: Semua Wallet Archived (AUD-2.1-02 & AUD-2.1-03)
    // ------------------------------------------------------------------------
    test('4. Semua Wallet Archived: hasDefaultWallet is false and defaultWallet is null', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      // Insert 2 wallets, both archived with valid archived_at
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, archived_at, created_at, updated_at)
        VALUES ('w_arc_1', 'journal_default', 'Dompet Lama 1', 'BANK', 'IDR', 50000, 1, $baseEpoch, $baseEpoch, $baseEpoch);
      ''');
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, archived_at, created_at, updated_at)
        VALUES ('w_arc_2', 'journal_default', 'Dompet Lama 2', 'EWALLET', 'IDR', 20000, 1, $baseEpoch, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      expect(state.isReady, isTrue);
      expect(state.wallets.length, equals(2));
      expect(state.activeWallets, isEmpty);

      // Rule: Default wallet must NEVER point to an archived wallet
      expect(state.defaultWalletIdOrNull, isNull);
      expect(state.hasDefaultWallet, isFalse);
      expect(state.defaultWallet, isNull);

      // But archived wallets remain readable for history
      expect(state.getWalletName('w_arc_1'), equals('Dompet Lama 1'));
      expect(state.getWalletName('w_arc_2'), equals('Dompet Lama 2'));

      await db.close();
    });

    // ------------------------------------------------------------------------
    // Scenario 5 & 6: Campuran Wallet Aktif dan Archived
    // ------------------------------------------------------------------------
    test('5. Campuran Wallet Aktif & Archived: Default wallet resolves only to active wallet', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, archived_at, created_at, updated_at)
        VALUES ('w_arc_first', 'journal_default', 'Dompet Arsip Pertama', 'BANK', 'IDR', 50000, 1, $baseEpoch, $baseEpoch, $baseEpoch);
      ''');
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
        VALUES ('w_act_second', 'journal_default', 'Dompet Aktif Kedua', 'CASH', 'IDR', 250000, 0, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      expect(state.isReady, isTrue);
      expect(state.wallets.length, equals(2));
      expect(state.activeWallets.length, equals(1));

      // Must pick the active wallet, NOT the first archived wallet
      expect(state.defaultWalletIdOrNull, equals('w_act_second'));
      expect(state.hasDefaultWallet, isTrue);
      expect(state.defaultWallet?.id, equals('w_act_second'));
      expect(state.defaultWallet?.name, equals('Dompet Aktif Kedua'));

      await db.close();
    });

    // ------------------------------------------------------------------------
    // Scenario 9 & 10: Quick Capture & Manual Entry Zero-State (AUD-2.1-05)
    // ------------------------------------------------------------------------
    testWidgets('6. ManualEntrySheet: Opens safely without Dropdown assertion and disables saving when 0 wallets', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      expect(state.hasDefaultWallet, isFalse);
      expect(state.activeWallets, isEmpty);

      // Mount ManualEntrySheet in zero-wallet state
      await tester.pumpWidget(buildTestApp(Scaffold(
        body: ManualEntrySheet(state: state),
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Verified: Mounts without Dropdown assertion error
      expect(find.byType(ManualEntrySheet), findsOneWidget);
      expect(find.text('Belum ada dompet aktif'), findsOneWidget);

      // Verified: Save button is disabled (onPressed is null)
      final saveBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Simpan Transaksi'));
      expect(saveBtn.onPressed, isNull);

      await state.disposeAsync();
      await db.close();
    });

    testWidgets('7. QuickCaptureSheet: Disables save for financial parsed items when 0 wallets exist', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      await tester.pumpWidget(buildTestApp(Scaffold(
        body: QuickCaptureSheet(state: state),
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Enter a financial transaction text
      final textField = find.byType(TextField);
      await tester.enterText(textField, 'Beli kopi 25rb');
      await tester.pump();

      // Tap Parse button
      final parseBtn = find.text('Proses Masukan');
      await tester.tap(parseBtn);
      // Wait for the 60ms simulated parsing delay
      await tester.pump(const Duration(milliseconds: 150));

      // Warning banner must be visible
      expect(find.textContaining('Belum ada dompet aktif'), findsOneWidget);

      // Save button must be disabled
      final saveBtn = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Simpan Catatan'));
      expect(saveBtn.onPressed, isNull);

      await db.close();
    });

    // ------------------------------------------------------------------------
    // Scenario 11: Transaksi Lama dengan Referensi Wallet Tidak Tersedia (AUD-2.1-04)
    // ------------------------------------------------------------------------
    testWidgets('8. Consumer UI: HomeScreen and JournalScreen render transaction with missing wallet without crash', (tester) async {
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

      // Inject transaction with non-existent walletId directly into state cache
      state.addTransaction(TransactionItem(
        id: 'tx_orphan',
        description: 'Nasi Padang Yatim',
        amount: 45000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_deleted',
        journalId: state.activeJournalId,
        timestamp: DateTime.now(),
      ));

      expect(state.wallets, isEmpty);
      expect(state.transactions.length, equals(1));
      expect(state.recentTransactions.length, equals(1));

      // 1. Mount HomeScreen inside Scaffold: must not crash
      await tester.pumpWidget(buildTestApp(Scaffold(
        body: HomeScreen(
          state: state,
          onNavigateToJournal: () {},
          onOpenQuickCapture: () {},
        ),
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Nasi Padang Yatim'), findsOneWidget);
      expect(find.text('Dompet Tidak Dikenal'), findsOneWidget);

      // 2. Mount JournalScreen inside Scaffold: must not crash
      await tester.pumpWidget(buildTestApp(Scaffold(
        body: JournalScreen(
          state: state,
          onOpenQuickCapture: () {},
        ),
      )));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(JournalScreen), findsOneWidget);
      expect(find.text('Nasi Padang Yatim'), findsOneWidget);

      FlutterError.onError = originalOnError;
      await db.close();
    });

    // ------------------------------------------------------------------------
    // Scenario 12: Hydration Gagal & Konsistensi Transaksi (AUD-2.1-06)
    // ------------------------------------------------------------------------
    test('9. Consistent Hydration Snapshot: Hydration failure in transaction does NOT publish partial cache', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      // Seed 1 wallet
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
        VALUES ('w_seed', 'journal_default', 'Dompet Asli', 'CASH', 'IDR', 100000, 0, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      // Close database connection before initialization to force transaction failure
      await db.close();

      final state = RinariState(repositories: repos);
      final initialMockWalletsCount = state.wallets.length;

      // Initialize should fail because db is closed
      await state.initialize();

      expect(state.status, StateStatus.error);
      expect(state.hasError, isTrue);
      // Cache must NOT be cleared or partially published; remains mock data or prior cache
      expect(state.wallets.length, equals(initialMockWalletsCount));
    });

    // ------------------------------------------------------------------------
    // Scenario 13: Full Lifecycle & RFC 4180 Escaped CSV Export
    // ------------------------------------------------------------------------
    test('10. Full Lifecycle: CSV export properly escapes quotes in category, wallet, and journal', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customStatement('UPDATE journal_contexts SET is_default = 0;');
      await db.customStatement('''
        INSERT INTO journal_contexts (id, name, is_default, created_at, updated_at)
        VALUES ('j_biz', 'Bisnis "VIP"', 1, $baseEpoch, $baseEpoch);
      ''');
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
        VALUES ('w_bank', 'j_biz', 'Bank "BCA"', 'BANK', 'IDR', 500000, 0, $baseEpoch, $baseEpoch);
      ''');
      await db.customStatement("UPDATE categories SET journal_id = 'j_biz';");
      final nowEpoch = DateTime.now().millisecondsSinceEpoch;
      await db.customStatement('''
        INSERT INTO transactions (
          id, wallet_id, journal_id, category_id, type, amount, converted_amount,
          original_currency_code, converted_currency_code, exchange_rate_scaled,
          timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
          is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
        ) VALUES (
          'tx_quote', 'w_bank', 'j_biz', 'food', 'EXPENSE', 50000, 50000,
          'IDR', 'IDR', 100000000, $nowEpoch, 'Asia/Jakarta', 420, 'Makan "Enak"', 'PENDING',
          0, 0, 0, 0, 0, $nowEpoch, $nowEpoch
        );
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();

      final csv = state.exportTransactionsAsCsv();
      // RFC 4180 double-quote escaping check
      expect(csv, contains('"Makan ""Enak"""'));
      expect(csv, contains('"Bank ""BCA"""'));
      expect(csv, contains('"Bisnis ""VIP"""'));

      await state.disposeAsync();
      await db.close();
    });
  });
}
