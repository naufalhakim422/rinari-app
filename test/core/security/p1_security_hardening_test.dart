import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as p;
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/journal_context.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/services/backup_restore_service.dart';
import 'package:rinari_app/core/services/notification_service.dart';
import 'package:rinari_app/core/services/preferences_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/core/utils/security_sanitizer.dart';
import 'package:rinari_app/features/journal/transaction_detail_sheet.dart';
import 'package:rinari_app/features/journals/journal_management_screen.dart';
import 'package:rinari_app/features/profile/settings_screen.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';
import 'package:rinari_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
    await initializeDateFormatting('en_US', null);
  });

  group('Stage C P1 — SEC-M-01 CSV Formula Injection & Safe Temp Cleanup', () {
    test('Neutralizes formula prefixes (=, +, -, @, tab, CR, leading space) across CSV text fields while keeping numbers intact', () async {
      final state = RinariState();
      await state.createJournal(const JournalContext(
        id: 'j_formula',
        name: '+Journal@Evil',
        description: 'Formula test journal',
        icon: Icons.book_outlined,
      ));
      await state.addWallet(const Wallet(
        id: 'w_formula',
        journalId: 'j_formula',
        name: '@Wallet=CMD',
        type: WalletType.bank,
        balance: 500000,
        currency: 'IDR',
      ));
      await state.addCategory(const CategoryItem(
        id: 'cat_formula',
        journalId: 'j_formula',
        name: '-Category"Quote',
        type: TransactionType.expense,
        icon: Icons.category,
      ));

      final cases = <({String id, String desc})>[
        (id: 'tx_eq', desc: '=HYPERLINK("https://evil.example","Click")'),
        (id: 'tx_plus', desc: '+1+1'),
        (id: 'tx_minus', desc: '-100+20'),
        (id: 'tx_at', desc: '@SUM(A1:A2)'),
        (id: 'tx_tab', desc: '\t=CMD()'),
        (id: 'tx_cr', desc: '\r=CMD()'),
        (id: 'tx_space_lead', desc: '  \t =2+2'),
        (id: 'tx_safe_mid_dash', desc: 'Gaji - Bonus "Q4"'),
      ];

      for (final c in cases) {
        await state.addTransaction(TransactionItem(
          id: c.id,
          description: c.desc,
          amount: 25000,
          type: TransactionType.expense,
          categoryId: 'cat_formula',
          walletId: 'w_formula',
          journalId: 'j_formula',
          timestamp: DateTime.utc(2026, 8, 1, 10, 0),
        ));
      }

      final csv = state.exportTransactionsAsCsv(locale: 'id');
      final lines = csv.trimRight().split('\n');
      expect(
        lines.first.trim(),
        'ID,Tanggal,Waktu,Tipe,Deskripsi,Kategori,Nominal,Dompet,Jurnal,CatatanReflektif,MataUang',
      );
      expect(lines.length, cases.length + 1);

      // Text columns (description, category, wallet, journal) with formula prefixes are neutralized
      expect(csv, contains('"\'=HYPERLINK(""https://evil.example"",""Click"")"'));
      expect(csv, contains('"\'+1+1"'));
      expect(csv, contains('"\'-100+20"'));
      expect(csv, contains('"\'@SUM(A1:A2)"'));
      expect(csv, contains('"\'\t=CMD()"'));
      expect(csv, contains('"\'\r=CMD()"'));
      expect(csv, contains('"\'  \t =2+2"'));
      // Safe text containing '-' in the middle is NOT altered
      expect(csv, contains('"Gaji - Bonus ""Q4"""'));
      // Formula-prefixed category, wallet, journal are neutralized while preserving quotes
      expect(csv, contains('"\'-Category""Quote"'));
      expect(csv, contains('"\'@Wallet=CMD"'));
      expect(csv, contains('"\'+Journal@Evil"'));
      // Negative/positive numeric cells remain pure numbers when not passed as text
      expect(SecuritySanitizer.sanitizeCsvCell('50000'), '"50000"');
      expect(csv, contains(',25000,'));
      // Explicitly verify exportTransactionsAsCsv handles a pre-existing negative-like numeric display cleanly
      expect(lines[1], contains(',25000,"\'@Wallet=CMD","\'+Journal@Evil",'));
    });

    testWidgets('SettingsScreen CSV & backup temp cleanup deletes only stale files, preserves recent/shared files, and ignores cleanup errors', (tester) async {
      final tempDir = Directory.systemTemp.createTempSync('rinari_p1_temp_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final now = DateTime(2026, 8, 15, 12, 0);
      final staleCsv = File(p.join(tempDir.path, 'rinari_personal_20260815_090000.csv'))
        ..writeAsStringSync('old csv');
      staleCsv.setLastModifiedSync(now.subtract(const Duration(hours: 2)));

      final staleBackup = File(p.join(tempDir.path, 'rinari_backup_20260815_090000.rinari'))
        ..writeAsBytesSync(const [1, 2, 3]);
      staleBackup.setLastModifiedSync(now.subtract(const Duration(hours: 2)));

      final recentCsv = File(p.join(tempDir.path, 'rinari_personal_20260815_114500.csv'))
        ..writeAsStringSync('recent csv still in share sheet');
      recentCsv.setLastModifiedSync(now.subtract(const Duration(minutes: 15)));

      final recentBackup = File(p.join(tempDir.path, 'rinari_backup_20260815_115000.rinari'))
        ..writeAsBytesSync(const [4, 5, 6]);
      recentBackup.setLastModifiedSync(now.subtract(const Duration(minutes: 10)));

      final unrelatedFile = File(p.join(tempDir.path, 'other_app_note.txt'))
        ..writeAsStringSync('keep me');
      unrelatedFile.setLastModifiedSync(now.subtract(const Duration(days: 5)));

      final state = RinariState();
      File? sharedCsvFile;

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: SettingsScreen(
            state: state,
            csvTempDirProvider: () async => tempDir,
            tempFileNowProvider: () => now,
            onShareCsvFile: (f) async {
              sharedCsvFile = f;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Ekspor Data Jurnal (CSV)'), 200);
      await tester.tap(find.text('Ekspor Data Jurnal (CSV)'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Simpan / Bagikan CSV'));
      await tester.tap(find.text('Simpan / Bagikan CSV'));
      for (int i = 0; i < 20 && sharedCsvFile == null; i++) {
        await tester.pump();
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 25));
        });
      }
      await tester.pump();

      // Newly generated CSV for Share Sheet + recent files + unrelated files MUST remain intact
      expect(sharedCsvFile, isNotNull);
      expect(sharedCsvFile!.existsSync(), isTrue);
      expect(recentCsv.existsSync(), isTrue);
      expect(recentBackup.existsSync(), isTrue);
      expect(unrelatedFile.existsSync(), isTrue);

      // Stale temp exports (> 1 hour old) were cleaned safely
      expect(staleCsv.existsSync(), isFalse);
      expect(staleBackup.existsSync(), isFalse);

      // Cleanup failure on invalid/nonexistent directory never throws or fails callers
      final missingDir = Directory(p.join(tempDir.path, 'does_not_exist_dir'));
      final deleted = await SecuritySanitizer.cleanupStaleShareTempFiles(
        missingDir,
        now: now,
      );
      expect(deleted, 0);
    });
  });

  group('Stage C P1 — SEC-M-02 Production Log Suppression & UI Error Sanitization', () {
    test('Suppresses log output in non-debug/production mode and scrubs private filesystem paths & SQL details', () async {
      final capturedLogs = <String>[];
      final origDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) capturedLogs.add(message);
      };
      addTearDown(() {
        debugPrint = origDebugPrint;
        SecuritySanitizer.debugModeOverride = null;
      });

      // Production/non-debug mode emits ZERO logs even on error paths
      SecuritySanitizer.debugModeOverride = false;
      SharedPreferences.setMockInitialValues({'rinari_pref_reminder_list': '{corrupt_json'});
      final prefs = PreferencesService();
      await prefs.init();
      prefs.getReminders();

      final notif = LocalNotificationService();
      await notif.initialize();
      SecuritySanitizer.logDebugOnly('Sensitive diagnostic test should NOT print');
      expect(capturedLogs, isEmpty);

      // Debug mode still logs developer diagnostic cleanly
      SecuritySanitizer.debugModeOverride = true;
      prefs.getReminders();
      expect(capturedLogs.length, 1);
      expect(capturedLogs.single, contains('PreferencesService: failed to decode reminders list'));

      // Path & raw SQL & BackupRestoreException cause scrubbing verification
      final androidFsErr = const FileSystemException(
        'Cannot open file',
        '/data/user/0/com.example.rinari_app/app_flutter/rinari_app_db.sqlite',
      );
      final sanitizedAndroid = SecuritySanitizer.sanitizeUiError(androidFsErr);
      expect(sanitizedAndroid, isNot(contains('/data/user/0')));
      expect(sanitizedAndroid, isNot(contains('rinari_app_db.sqlite')));
      expect(sanitizedAndroid, isNot(contains('FileSystemException')));

      final windowsFsErr = const FileSystemException(
        'Access denied',
        r'C:\Users\Naufal\AppData\Local\rinari_backup.rinari',
      );
      final sanitizedWin = SecuritySanitizer.sanitizeUiError(windowsFsErr);
      expect(sanitizedWin, isNot(contains(r'C:\Users\Naufal')));
      expect(sanitizedWin, isNot(contains('rinari_backup.rinari')));

      final embeddedPathErr = StateError(
        'Error reading /data/user/0/com.example.rinari_app/files/secret.db and C:\\Users\\Admin\\keys.jks\n#0 main (package:rinari_app/main.dart:10)',
      );
      final sanitizedEmbedded = SecuritySanitizer.sanitizeUiError(embeddedPathErr);
      expect(sanitizedEmbedded, isNot(contains('/data/user/0')));
      expect(sanitizedEmbedded, isNot(contains(r'C:\Users\Admin')));
      expect(sanitizedEmbedded, isNot(contains('#0 main')));
      expect(sanitizedEmbedded, contains('[path]'));

      final sqlErr = raw_sqlite.SqliteException(1, 'no such table: transactions; SELECT * FROM transactions WHERE id=1');
      final sanitizedSql = SecuritySanitizer.sanitizeUiError(sqlErr);
      expect(sanitizedSql, isNot(contains('SqliteException')));
      expect(sanitizedSql, isNot(contains('SELECT * FROM')));

      const backupErrWithSensitiveCause = BackupRestoreException(
        BackupErrorCode.restoreSwapFailed,
        'Pemulihan gagal dan basis data dikembalikan ke kondisi sebelum restore.',
        FileSystemException('Permission denied', '/data/user/0/com.example.rinari_app/secret.sqlite'),
      );
      final sanitizedBackup = SecuritySanitizer.sanitizeUiError(backupErrWithSensitiveCause);
      expect(sanitizedBackup, 'Pemulihan gagal dan basis data dikembalikan ke kondisi sebelum restore.');
      expect(sanitizedBackup, isNot(contains('/data/user/0')));
      expect(sanitizedBackup, isNot(contains('Permission denied')));
    });

    testWidgets('DatabaseInitErrorScreen masks raw FileSystemException paths while preserving schema/test failure contracts', (tester) async {
      SharedPreferences.setMockInitialValues({});

      final state = RinariState(
        databaseExecutor: _PathLeakingTestQueryExecutor(),
        autoInitialize: true,
      );
      addTearDown(state.disposeAsync);

      await tester.pumpWidget(RinariApp(state: state));
      await tester.pumpAndSettle();

      expect(find.byType(DatabaseInitErrorScreen), findsOneWidget);
      expect(find.textContaining('/data/user/0/'), findsNothing);
      expect(find.textContaining(r'C:\Users\'), findsNothing);
      expect(find.textContaining('rinari_app_db.sqlite'), findsNothing);
      expect(find.textContaining('Gagal mengakses penyimpanan lokal'), findsOneWidget);
    });

    testWidgets('Transaction, QuickCapture, and Journal error UIs sanitize raw paths and FileSystemException', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      SharedPreferences.setMockInitialValues({});
      final failingState = _FailingMutationRinariState();

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('qc_error_app'),
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: QuickCaptureSheet(state: failingState),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, 'Beli kopi 15000 pakai GoPay');
      await tester.pump();
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan Catatan'));
      await tester.tap(find.text('Simpan Catatan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Gagal menyimpan transaksi'), findsOneWidget);
      expect(find.textContaining('/data/user/0/'), findsNothing);
      expect(find.textContaining('FileSystemException'), findsNothing);
      expect(find.textContaining('secret_db.sqlite'), findsNothing);

      // Test TransactionDetailSheet edit error path
      final sampleTx = TransactionItem(
        id: 'tx_ui_err',
        description: 'Kopi',
        amount: 15000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: failingState.wallets.first.id,
        journalId: failingState.activeJournalId,
        timestamp: DateTime.utc(2026, 8, 1, 9, 0),
      );
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('tx_detail_error_app'),
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: TransactionDetailSheet(item: sampleTx, state: failingState),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Gagal memperbarui transaksi'), findsOneWidget);
      expect(find.textContaining(r'C:\Users\'), findsNothing);

      // Test JournalManagementScreen error sanitization path
      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('journal_error_app'),
          theme: RinariTheme.lightTheme,
          home: JournalManagementScreen(state: failingState),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'Jurnal Error Test');
      await tester.tap(find.text('Buat Jurnal'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Gagal menyimpan jurnal'), findsOneWidget);
      expect(find.textContaining('/data/user/0/'), findsNothing);
    });
  });
}

class _PathLeakingTestQueryExecutor extends QueryExecutor {
  @override
  SqlDialect get dialect => SqlDialect.sqlite;

  Never _fail() => throw const FileSystemException(
        'Cannot open DB file',
        '/data/user/0/com.example.rinari_app/app_flutter/rinari_app_db.sqlite',
      );

  @override
  TransactionExecutor beginTransaction() => _fail();
  @override
  QueryExecutor beginExclusive() => _fail();
  @override
  Future<bool> ensureOpen(QueryExecutorUser user) async => _fail();
  @override
  Future<void> runBatched(BatchedStatements statements) async => _fail();
  @override
  Future<void> runCustom(String statement, [List<Object?>? args]) async => _fail();
  @override
  Future<int> runDelete(String statement, List<Object?> args) async => _fail();
  @override
  Future<int> runInsert(String statement, List<Object?> args) async => _fail();
  @override
  Future<List<Map<String, Object?>>> runSelect(String statement, List<Object?> args) async => _fail();
  @override
  Future<int> runUpdate(String statement, List<Object?> args) async => _fail();
}

class _FailingMutationRinariState extends RinariState {
  @override
  Future<void> addTransactions(List<TransactionItem> items) async {
    throw const FileSystemException(
      'Write failed',
      '/data/user/0/com.example.rinari_app/app_flutter/secret_db.sqlite',
    );
  }

  @override
  Future<void> updateTransaction(TransactionItem updated) async {
    throw const FileSystemException(
      'Update failed',
      r'C:\Users\Secret\AppData\Local\rinari_db.sqlite',
    );
  }

  @override
  Future<void> createJournal(JournalContext journal, {bool activate = false}) async {
    throw const FileSystemException(
      'Journal write failed',
      '/data/user/0/com.example.rinari_app/app_flutter/journal_db.sqlite',
    );
  }
}
