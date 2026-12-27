import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:path/path.dart' as p;
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/services/backup_restore_service.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/features/profile/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqlite3/sqlite3.dart' as raw_sqlite;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('Stage B — Encrypted SQLite Backup & Restore', () {
    late Directory tempRoot;

    setUp(() {
      tempRoot = Directory.systemTemp.createTempSync('rinari_backup_test_');
    });

    tearDown(() {
      if (tempRoot.existsSync()) {
        try {
          tempRoot.deleteSync(recursive: true);
        } catch (_) {}
      }
    });

    Future<RinariState> createInitializedDiskState(File dbFile) async {
      final state = RinariState(
        databaseExecutorFactory: () => NativeDatabase(dbFile),
        databaseFileProvider: () async => dbFile,
      );
      await state.initialize();
      return state;
    }

    test('1. Rejects in-memory database backup cleanly without crash', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });
      await state.initialize();

      final backupFile = File(p.join(tempRoot.path, 'mem_fail.rinari'));
      await expectLater(
        () => state.createEncryptedBackup(
          outputFile: backupFile,
          passphrase: 'StrongPassphrase123!',
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.inMemoryDatabaseUnsupported,
          ),
        ),
      );
      expect(backupFile.existsSync(), isFalse);
    });

    test('2. Rejects passphrase under 12 chars (11 chars rejected, 12 chars accepted) and ensures distinct random salt/nonce', () async {
      final dbFile = File(p.join(tempRoot.path, 'crypto_source.sqlite'));
      final state = await createInitializedDiskState(dbFile);
      addTearDown(state.disposeAsync);

      await state.addWallet(const Wallet(
        id: 'w_bk_1',
        journalId: 'journal_default',
        name: 'Dompet Utama',
        type: WalletType.bank,
        balance: 500000,
        currency: 'IDR',
      ));

      final outA = File(p.join(tempRoot.path, 'bk_a.rinari'));
      final outB = File(p.join(tempRoot.path, 'bk_b.rinari'));

      // Boundary: 11-character passphrase + weak whitespace/repeated passphrases MUST be rejected
      const weakPassphrases = <String>[
        '12345678901', // 11 chars
        '            ', // 12 spaces
        '\t\n \r\t\n \r\t\n  ', // 12 whitespace chars
        'aaaaaaaaaaaa', // 12 identical letters
        '111111111111', // 12 identical digits
        ' Abcdef123456', // leading space
        'Abcdef123456 ', // trailing space
      ];
      for (final badPass in weakPassphrases) {
        await expectLater(
          () => state.createEncryptedBackup(
            outputFile: outA,
            passphrase: badPass,
            workingRootDir: tempRoot,
          ),
          throwsA(
            isA<BackupRestoreException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.invalidPassphrase,
            ),
          ),
        );
        expect(outA.existsSync(), isFalse);
      }

      // Boundary: exact 12-character valid passphrase MUST be accepted for backup & inspect
      const pass12 = 'Abcdef123456';
      expect(pass12.length, 12);
      final res12 = await state.createEncryptedBackup(
        outputFile: outA,
        passphrase: pass12,
        workingRootDir: tempRoot,
      );
      expect(res12.encryptedByteLength, greaterThan(0));

      for (final badInspectPass in weakPassphrases) {
        await expectLater(
          () => state.inspectEncryptedBackup(
            backupFile: outA,
            passphrase: badInspectPass,
            workingRootDir: tempRoot,
          ),
          throwsA(
            isA<BackupRestoreException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.invalidPassphrase,
            ),
          ),
        );
      }

      final inspect12 = await state.inspectEncryptedBackup(
        backupFile: outA,
        passphrase: pass12,
        workingRootDir: tempRoot,
      );
      addTearDown(inspect12.disposeStaging);
      expect(inspect12.walletCount, 1);

      final resA = await state.createEncryptedBackup(
        outputFile: outA,
        passphrase: 'MySecretPassword!2026',
        workingRootDir: tempRoot,
      );
      final resB = await state.createEncryptedBackup(
        outputFile: outB,
        passphrase: 'MySecretPassword!2026',
        workingRootDir: tempRoot,
      );

      final bytesA = await outA.readAsBytes();
      final bytesB = await outB.readAsBytes();
      expect(bytesA, isNot(equals(bytesB)));
      expect(utf8.decode(bytesA.sublist(0, 12)), BackupRestoreService.kMagic);
      // Plaintext SQLite magic must NEVER appear in encrypted container
      expect(utf8.decode(bytesA, allowMalformed: true), isNot(contains('SQLite format 3')));
      expect(utf8.decode(bytesA, allowMalformed: true), isNot(contains('Dompet Utama')));
      expect(resA.payloadSha256, resB.payloadSha256);
    });

    test('3. Captures uncommitted WAL-mode transactions via wal_checkpoint + VACUUM INTO and restores them', () async {
      final dbFile = File(p.join(tempRoot.path, 'wal_live.sqlite'));
      final state = await createInitializedDiskState(dbFile);
      addTearDown(state.disposeAsync);

      // Force WAL mode explicitly to simulate Android WAL behavior
      await state.repositories!.db.customSelect('PRAGMA journal_mode = WAL;').get();
      final jmRows = await state.repositories!.db.customSelect('PRAGMA journal_mode;').get();
      expect(jmRows.first.data.values.first.toString().toLowerCase(), 'wal');

      await state.addWallet(const Wallet(
        id: 'w_wal_idr',
        journalId: 'journal_default',
        name: 'Dompet WAL',
        type: WalletType.cash,
        balance: 1000000,
        currency: 'IDR',
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_wal_1',
        description: 'Transaksi Terbaru Di WAL',
        amount: 75000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_wal_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 6, 15, 10, 0),
      ));

      final backupFile = File(p.join(tempRoot.path, 'wal_backup.rinari'));
      final created = await state.createEncryptedBackup(
        outputFile: backupFile,
        passphrase: 'WalPassphrase#2026',
        workingRootDir: tempRoot,
      );
      expect(created.walletCount, 1);
      expect(created.transactionCount, 1);

      // Mutate active DB AFTER backup: add another expense and delete old transaction
      await state.addTransaction(TransactionItem(
        id: 'tx_after_backup',
        description: 'Setelah Backup',
        amount: 200000,
        type: TransactionType.expense,
        categoryId: 'shopping',
        walletId: 'w_wal_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 6, 16, 10, 0),
      ));
      expect(state.wallets.firstWhere((w) => w.id == 'w_wal_idr').balance, 725000.0);

      // Inspect & verify staging first without overwriting active DB
      final inspection = await state.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: 'WalPassphrase#2026',
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);
      expect(inspection.transactionCount, 1);
      expect(inspection.walletCount, 1);
      expect(inspection.schemaVersion, 3);
      // Active state must STILL show 725,000 before confirmed restore
      expect(state.wallets.firstWhere((w) => w.id == 'w_wal_idr').balance, 725000.0);

      // Attempt without user confirmation must fail and preserve active data
      await expectLater(
        () => state.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: false,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.restoreConfirmationRequired,
          ),
        ),
      );
      expect(state.wallets.firstWhere((w) => w.id == 'w_wal_idr').balance, 725000.0);

      // Confirmed restore rolls database back to backup snapshot cleanly
      await state.restoreFromVerifiedBackup(
        inspection: inspection,
        userConfirmedOverwrite: true,
      );
      expect(state.transactions.map((t) => t.id).toList(), ['tx_wal_1']);
      expect(state.wallets.firstWhere((w) => w.id == 'w_wal_idr').balance, 925000.0);

      // Foreign keys & 39 mandatory triggers must still be enforced after restore
      await state.repositories!.validateSchema();
      final fkRows = await state.repositories!.db.customSelect('PRAGMA foreign_keys;').get();
      expect(fkRows.first.data.values.first, 1);
    });

    test('4. Rejects wrong passphrase, tampered ciphertext, tampered header, and corrupted SQLite payload without harming active DB', () async {
      final dbFile = File(p.join(tempRoot.path, 'tamper_active.sqlite'));
      final state = await createInitializedDiskState(dbFile);
      addTearDown(state.disposeAsync);

      await state.addWallet(const Wallet(
        id: 'w_safe_active',
        journalId: 'journal_default',
        name: 'Dompet Aktif Aman',
        type: WalletType.cash,
        balance: 300000,
        currency: 'IDR',
      ));

      final backupFile = File(p.join(tempRoot.path, 'valid.rinari'));
      await state.createEncryptedBackup(
        outputFile: backupFile,
        passphrase: 'CorrectPassword99',
        workingRootDir: tempRoot,
      );

      // A. Wrong passphrase
      await expectLater(
        () => state.inspectEncryptedBackup(
          backupFile: backupFile,
          passphrase: 'WrongPassword99',
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.decryptionOrTamperFailed,
          ),
        ),
      );

      // B. Tamper 1 byte in ciphertext
      final validBytes = await backupFile.readAsBytes();
      final tamperedCipherBytes = Uint8List.fromList(validBytes);
      tamperedCipherBytes[tamperedCipherBytes.length - 20] ^= 0xFF;
      final tamperedCipherFile = File(p.join(tempRoot.path, 'tampered_cipher.rinari'));
      await tamperedCipherFile.writeAsBytes(tamperedCipherBytes, flush: true);

      await expectLater(
        () => state.inspectEncryptedBackup(
          backupFile: tamperedCipherFile,
          passphrase: 'CorrectPassword99',
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.decryptionOrTamperFailed,
          ),
        ),
      );

      // C. Tamper header (modify payloadSha256 character inside JSON header -> AAD fails!)
      const lenOffset = BackupRestoreService.kMagic.length;
      final headerLen = ByteData.sublistView(
        validBytes,
        lenOffset,
        lenOffset + 4,
      ).getUint32(0, Endian.big);
      final headerJson = jsonDecode(
        utf8.decode(validBytes.sublist(lenOffset + 4, lenOffset + 4 + headerLen)),
      ) as Map<String, dynamic>;
      final tamperedHeaderFile = File(p.join(tempRoot.path, 'tampered_header.rinari'));
      final tamperedHeaderBytes = Uint8List.fromList(validBytes);
      // Flip 1 byte inside header JSON (same length)
      tamperedHeaderBytes[lenOffset + 10] ^= 0x01;
      await tamperedHeaderFile.writeAsBytes(tamperedHeaderBytes, flush: true);
      expect(headerJson['cipher'], 'AES-256-GCM');

      await expectLater(
        () => state.inspectEncryptedBackup(
          backupFile: tamperedHeaderFile,
          passphrase: 'CorrectPassword99',
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            anyOf(
              BackupErrorCode.decryptionOrTamperFailed,
              BackupErrorCode.invalidBackupFormat,
            ),
          ),
        ),
      );

      // D. Encrypted payload that is NOT valid SQLite (non-SQLite bytes) -> rejected in staging
      final service = BackupRestoreService();
      final fakePlain = Uint8List.fromList(utf8.encode('NOT A SQLITE DATABASE AT ALL'));
      final fakeSha = await service.computeSha256Hex(fakePlain);
      final fakeContainer = await service.encryptSnapshotBytes(
        sqliteBytes: fakePlain,
        passphrase: 'CorrectPassword99',
        payloadSha256: fakeSha,
        schemaVersion: 3,
        createdAtUtc: DateTime.now().toUtc(),
        journalCount: 1,
        walletCount: 1,
        transactionCount: 0,
      );
      final fakeSqliteFile = File(p.join(tempRoot.path, 'not_sqlite.rinari'));
      await fakeSqliteFile.writeAsBytes(fakeContainer, flush: true);

      await expectLater(
        () => state.inspectEncryptedBackup(
          backupFile: fakeSqliteFile,
          passphrase: 'CorrectPassword99',
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.invalidSqlitePayload,
          ),
        ),
      );

      // E. Valid SQLite file missing mandatory triggers -> rejected in staging
      final incompleteDbFile = File(p.join(tempRoot.path, 'incomplete.sqlite'));
      final rawDb = raw_sqlite.sqlite3.open(incompleteDbFile.path);
      rawDb.execute('PRAGMA user_version = 3;');
      rawDb.execute('CREATE TABLE journal_contexts (id TEXT PRIMARY KEY, is_archived INTEGER);');
      rawDb.dispose();
      final incompleteBytes = await incompleteDbFile.readAsBytes();
      final incompleteSha = await service.computeSha256Hex(incompleteBytes);
      final incompleteContainer = await service.encryptSnapshotBytes(
        sqliteBytes: incompleteBytes,
        passphrase: 'CorrectPassword99',
        payloadSha256: incompleteSha,
        schemaVersion: 3,
        createdAtUtc: DateTime.now().toUtc(),
        journalCount: 0,
        walletCount: 0,
        transactionCount: 0,
      );
      final incompleteBackupFile = File(p.join(tempRoot.path, 'incomplete.rinari'));
      await incompleteBackupFile.writeAsBytes(incompleteContainer, flush: true);

      await expectLater(
        () => state.inspectEncryptedBackup(
          backupFile: incompleteBackupFile,
          passphrase: 'CorrectPassword99',
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.invalidSqlitePayload,
          ),
        ),
      );

      // Active DB remains 100% untouched throughout all failed inspections
      expect(state.isReady, isTrue);
      expect(state.wallets.firstWhere((w) => w.id == 'w_safe_active').balance, 300000.0);
    });

    test('5. Atomic rollback restores original database completely when restore fails before commit or after file swap', () async {
      final dbFile = File(p.join(tempRoot.path, 'rollback_active.sqlite'));
      final state = await createInitializedDiskState(dbFile);
      addTearDown(state.disposeAsync);

      // State V1 (backup target): wallet balance 500,000
      await state.addWallet(const Wallet(
        id: 'w_rb_1',
        journalId: 'journal_default',
        name: 'Dompet Rollback',
        type: WalletType.bank,
        balance: 500000,
        currency: 'IDR',
      ));
      final backupFile = File(p.join(tempRoot.path, 'rb_v1.rinari'));
      await state.createEncryptedBackup(
        outputFile: backupFile,
        passphrase: 'RollbackPass123!',
        workingRootDir: tempRoot,
      );

      // Mutate active DB to V2: add expense 125,000 -> active balance 375,000
      await state.addTransaction(TransactionItem(
        id: 'tx_rb_v2',
        description: 'Transaksi Aktif Sebelum Restore',
        amount: 125000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_rb_1',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 6, 15, 11, 0),
      ));
      expect(state.wallets.firstWhere((w) => w.id == 'w_rb_1').balance, 375000.0);

      final inspection = await state.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: 'RollbackPass123!',
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);

      // Simulate failure AFTER the file swap occurred, before post-restore verification completes
      await expectLater(
        () => state.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: true,
          onAfterSwapBeforeVerify: () async {
            throw StateError('SIMULATED_POST_SWAP_FAILURE');
          },
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.restoreSwapFailed,
          ),
        ),
      );

      // Active state & disk DB MUST have rolled back cleanly to V2 (375,000 and tx_rb_v2 intact!)
      expect(state.isReady, isTrue);
      expect(state.wallets.firstWhere((w) => w.id == 'w_rb_1').balance, 375000.0);
      expect(state.transactions.map((t) => t.id).toList(), ['tx_rb_v2']);
      expect(
        await state.repositories!.transactions.calculateWalletBalance('w_rb_1'),
        375000,
      );
    });

    test('6. Rejects restore if staging file was tampered after inspection (checksum mismatch before swap)', () async {
      final dbFile = File(p.join(tempRoot.path, 'staging_tamper.sqlite'));
      final state = await createInitializedDiskState(dbFile);
      addTearDown(state.disposeAsync);

      await state.addWallet(const Wallet(
        id: 'w_st_1',
        journalId: 'journal_default',
        name: 'Dompet Staging Guard',
        type: WalletType.cash,
        balance: 250000,
        currency: 'IDR',
      ));

      final backupFile = File(p.join(tempRoot.path, 'st_valid.rinari'));
      await state.createEncryptedBackup(
        outputFile: backupFile,
        passphrase: 'StagingPassphrase88',
        workingRootDir: tempRoot,
      );

      final inspection = await state.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: 'StagingPassphrase88',
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);

      // Corrupt staging file after inspection
      final stBytes = await inspection.stagingDbFile.readAsBytes();
      stBytes[stBytes.length - 1] ^= 0xAA;
      await inspection.stagingDbFile.writeAsBytes(stBytes, flush: true);

      await expectLater(
        () => state.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: true,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.checksumMismatch,
          ),
        ),
      );
      expect(state.status, StateStatus.ready);
      expect(state.wallets.firstWhere((w) => w.id == 'w_st_1').balance, 250000.0);
    });

    Future<void> settleWithRealAsync(WidgetTester tester) async {
      await tester.pump();
      for (int i = 0; i < 400; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();
    }

    testWidgets('7. SettingsScreen UI flow creates encrypted backup, requires explicit consent checkbox, and restores data', (tester) async {
      final dbFile = File(p.join(tempRoot.path, 'ui_backup_restore.sqlite'));
      final state = await createInitializedDiskState(dbFile);
      addTearDown(state.disposeAsync);

      await state.addWallet(const Wallet(
        id: 'w_ui_bk',
        journalId: 'journal_default',
        name: 'BCA UI',
        type: WalletType.bank,
        balance: 800000,
        currency: 'IDR',
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_ui_bk_1',
        description: 'Gaji Awal',
        amount: 200000,
        type: TransactionType.income,
        categoryId: 'salary',
        walletId: 'w_ui_bk',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 6, 15, 9, 0),
      ));

      File? exportedBackupFile;

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: SettingsScreen(
            state: state,
            backupTempDirProvider: () async => tempRoot,
            backupFilePicker: () async => exportedBackupFile,
            onShareBackupFile: (f) async {
              exportedBackupFile = f;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Trigger encrypted backup dialog from SettingsScreen
      await tester.scrollUntilVisible(find.text('Cadangkan Data Terenkripsi'), 200);
      await tester.tap(find.text('Cadangkan Data Terenkripsi'));
      await tester.pumpAndSettle();

      // 11-char, whitespace-only, homogeneous, and leading/trailing-space passphrases rejected in UI
      await tester.enterText(find.byType(TextField).at(0), 'Short11Char');
      await tester.enterText(find.byType(TextField).at(1), 'Short11Char');
      await tester.tap(find.text('Buat Cadangan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Passphrase cadangan wajib diisi minimal 12 karakter.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).at(0), '            ');
      await tester.enterText(find.byType(TextField).at(1), '            ');
      await tester.tap(find.text('Buat Cadangan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Passphrase cadangan tidak boleh kosong atau hanya berisi spasi.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).at(0), 'aaaaaaaaaaaa');
      await tester.enterText(find.byType(TextField).at(1), 'aaaaaaaaaaaa');
      await tester.tap(find.text('Buat Cadangan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Passphrase cadangan terlalu lemah dan tidak boleh memakai satu karakter berulang.'),
        findsOneWidget,
      );

      await tester.enterText(find.byType(TextField).at(0), ' Abcdef123456');
      await tester.enterText(find.byType(TextField).at(1), ' Abcdef123456');
      await tester.tap(find.text('Buat Cadangan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Passphrase cadangan tidak boleh diawali atau diakhiri spasi.'),
        findsOneWidget,
      );

      // Mismatch validation check
      await tester.enterText(find.byType(TextField).at(0), 'StrongUiPass1!');
      await tester.enterText(find.byType(TextField).at(1), 'MismatchUiPass');
      await tester.tap(find.text('Buat Cadangan'));
      await tester.pumpAndSettle();
      expect(find.text('Konfirmasi passphrase tidak cocok.'), findsOneWidget);

      // Valid matching passphrases -> creates encrypted backup file
      await tester.enterText(find.byType(TextField).at(1), 'StrongUiPass1!');
      await tester.tap(find.text('Buat Cadangan'));
      await settleWithRealAsync(tester);

      expect(exportedBackupFile, isNotNull);
      expect(exportedBackupFile!.existsSync(), isTrue);

      // 2. Mutate live data after backup (spend 300,000 -> balance drops from 1,000,000 to 700,000)
      await state.addTransaction(TransactionItem(
        id: 'tx_ui_after',
        description: 'Belanja Baru',
        amount: 300000,
        type: TransactionType.expense,
        categoryId: 'shopping',
        walletId: 'w_ui_bk',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 6, 16, 12, 0),
      ));
      expect(state.wallets.firstWhere((w) => w.id == 'w_ui_bk').balance, 700000.0);

      // 3. Open restore flow via SettingsScreen
      await tester.tap(find.text('Pulihkan Data dari Cadangan'));
      await tester.pumpAndSettle();

      // Passphrase prompt -> enter passphrase and verify staging
      await tester.enterText(find.byType(TextField).first, 'StrongUiPass1!');
      await tester.tap(find.text('Verifikasi File'));
      await settleWithRealAsync(tester);

      // Confirmation dialog shows preview counts; confirm button is disabled until checkbox checked
      expect(find.text('Konfirmasi Pulihkan Data'), findsOneWidget);
      expect(find.textContaining('1 jurnal, 1 dompet, 1 transaksi'), findsOneWidget);
      final confirmBtnBefore = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Timpa & Pulihkan'),
      );
      expect(confirmBtnBefore.onPressed, isNull);
      expect(state.wallets.firstWhere((w) => w.id == 'w_ui_bk').balance, 700000.0);

      // Check consent checkbox and confirm restore
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Timpa & Pulihkan'));
      await settleWithRealAsync(tester);

      // Restored cleanly back to 1,000,000 and tx_ui_bk_1 only
      expect(state.wallets.firstWhere((w) => w.id == 'w_ui_bk').balance, 1000000.0);
      expect(state.transactions.map((t) => t.id).toList(), ['tx_ui_bk_1']);
    });

    Future<File> buildEncryptedSourceBackup(
      Directory workDir, {
      required String passphrase,
      required String walletId,
      required String walletName,
      required double balance,
      required String txId,
      required double txAmount,
    }) async {
      final srcDb = File(p.join(workDir.path, 'src_${walletId}_db.sqlite'));
      final srcState = await createInitializedDiskState(srcDb);
      try {
        await srcState.addWallet(Wallet(
          id: walletId,
          journalId: 'journal_default',
          name: walletName,
          type: WalletType.bank,
          balance: balance,
          currency: 'IDR',
        ));
        await srcState.addTransaction(TransactionItem(
          id: txId,
          description: 'Transaksi $walletName',
          amount: txAmount,
          type: TransactionType.income,
          categoryId: 'salary',
          walletId: walletId,
          journalId: 'journal_default',
          timestamp: DateTime.utc(2026, 7, 1, 10, 0),
        ));
        final outFile = File(p.join(workDir.path, 'bk_$walletId.rinari'));
        await srcState.createEncryptedBackup(
          outputFile: outFile,
          passphrase: passphrase,
          workingRootDir: workDir,
        );
        return outFile;
      } finally {
        await srcState.disposeAsync();
      }
    }

    Future<RinariState> createOldLiveState(File liveDbFile) async {
      final state = await createInitializedDiskState(liveDbFile);
      await state.addWallet(const Wallet(
        id: 'w_old_live',
        journalId: 'journal_default',
        name: 'Dompet Lama Live',
        type: WalletType.cash,
        balance: 900000,
        currency: 'IDR',
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_old_live',
        description: 'Gaji Lama',
        amount: 100000,
        type: TransactionType.income,
        categoryId: 'salary',
        walletId: 'w_old_live',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 6, 20, 8, 0),
      ));
      return state;
    }

    void expectNoLeftoverRecoveryArtifacts(File activeDbFile) {
      final journal = BackupRestoreService.journalFileForDatabase(activeDbFile);
      expect(journal.existsSync(), isFalse);
      final dbName = p.basename(activeDbFile.path);
      for (final entity in activeDbFile.parent.listSync(followLinks: false)) {
        final name = p.basename(entity.path);
        expect(name.startsWith('.rinari_rollback_'), isFalse);
        expect(name.startsWith('$dbName.swap_'), isFalse);
        expect(name.startsWith('$dbName.tmp_'), isFalse);
        expect(name.startsWith('$dbName.restore_journal.json.jtmp_'), isFalse);
      }
    }

    test('8. Cold-boot recovery after simulated crash right after safety copy preserves old DB and cleans orphan rollback dir', () async {
      const pass = 'CrashSafePass#2026';
      final backupFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_new_c1',
        walletName: 'Dompet Baru C1',
        balance: 500000,
        txId: 'tx_new_c1',
        txAmount: 250000,
      );

      final liveDb = File(p.join(tempRoot.path, 'live_c1.sqlite'));
      final liveState = await createOldLiveState(liveDb);
      addTearDown(liveState.disposeAsync);

      final inspection = await liveState.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);

      await expectLater(
        () => liveState.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.afterSafetyCopyCreated,
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      // No marker yet, but orphan rollback dir exists on disk before cold boot
      expect(BackupRestoreService.journalFileForDatabase(liveDb).existsSync(), isFalse);
      final rollbackDirsBefore = liveDb.parent
          .listSync(followLinks: false)
          .whereType<Directory>()
          .where((d) => p.basename(d.path).startsWith('.rinari_rollback_'))
          .toList();
      expect(rollbackDirsBefore, isNotEmpty);

      // Cold boot -> should preserve old DB and clean orphan rollback artifacts
      final coldBoot = await createInitializedDiskState(liveDb);
      addTearDown(coldBoot.disposeAsync);

      expect(coldBoot.status, StateStatus.ready);
      expect(
        coldBoot.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.cleanedOrphanArtifacts,
      );
      expect(coldBoot.wallets.firstWhere((w) => w.id == 'w_old_live').balance, 1000000.0);
      expect(coldBoot.wallets.any((w) => w.id == 'w_new_c1'), isFalse);
      expectNoLeftoverRecoveryArtifacts(liveDb);
    });

    test('9. Cold-boot recovery after simulated crash right after restore marker created rolls back cleanly to old DB', () async {
      const pass = 'CrashSafePass#2026';
      final backupFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_new_c2',
        walletName: 'Dompet Baru C2',
        balance: 400000,
        txId: 'tx_new_c2',
        txAmount: 100000,
      );

      final liveDb = File(p.join(tempRoot.path, 'live_c2.sqlite'));
      final liveState = await createOldLiveState(liveDb);
      addTearDown(liveState.disposeAsync);

      final inspection = await liveState.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);

      await expectLater(
        () => liveState.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.afterMarkerCreated,
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      final journalFile = BackupRestoreService.journalFileForDatabase(liveDb);
      expect(journalFile.existsSync(), isTrue);
      final parsed = RestoreJournal.fromJson(
        jsonDecode(journalFile.readAsStringSync()) as Map<String, dynamic>,
      );
      expect(parsed.stage, RestoreJournalStage.prepared);

      // Cold boot -> rolls back cleanly to old DB and deletes marker + rollbackDir
      final coldBoot = await createInitializedDiskState(liveDb);
      addTearDown(coldBoot.disposeAsync);

      expect(coldBoot.status, StateStatus.ready);
      expect(
        coldBoot.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.rolledBackToOriginal,
      );
      expect(coldBoot.wallets.firstWhere((w) => w.id == 'w_old_live').balance, 1000000.0);
      expect(coldBoot.transactions.map((t) => t.id).toList(), ['tx_old_live']);
      expectNoLeftoverRecoveryArtifacts(liveDb);
    });

    test('10. Cold-boot recovery after simulated crash right after sidecars handled restores old WAL DB intact', () async {
      const pass = 'CrashSafePass#2026';
      final backupFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_new_c3',
        walletName: 'Dompet Baru C3',
        balance: 300000,
        txId: 'tx_new_c3',
        txAmount: 50000,
      );

      final liveDb = File(p.join(tempRoot.path, 'live_c3.sqlite'));
      final liveState = await createOldLiveState(liveDb);
      addTearDown(liveState.disposeAsync);
      await liveState.repositories!.db.customSelect('PRAGMA journal_mode = WAL;').get();

      final inspection = await liveState.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);

      await expectLater(
        () => liveState.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.afterSidecarsHandled,
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      final journalFile = BackupRestoreService.journalFileForDatabase(liveDb);
      expect(journalFile.existsSync(), isTrue);
      final parsed = RestoreJournal.fromJson(
        jsonDecode(journalFile.readAsStringSync()) as Map<String, dynamic>,
      );
      expect(parsed.stage, RestoreJournalStage.sidecarsCleared);

      // Cold boot -> recovers old DB intact with schema/FK/triggers verified
      final coldBoot = await createInitializedDiskState(liveDb);
      addTearDown(coldBoot.disposeAsync);

      expect(coldBoot.status, StateStatus.ready);
      expect(
        coldBoot.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.rolledBackToOriginal,
      );
      expect(coldBoot.wallets.firstWhere((w) => w.id == 'w_old_live').balance, 1000000.0);
      expect(coldBoot.transactions.map((t) => t.id).toList(), ['tx_old_live']);
      expectNoLeftoverRecoveryArtifacts(liveDb);
    });

    test('11. Cold-boot recovery after active DB replaced: completes valid restore OR rolls back corrupted swapped DB', () async {
      const pass = 'CrashSafePass#2026';
      final backupFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_new_c4',
        walletName: 'Dompet Baru C4',
        balance: 500000,
        txId: 'tx_new_c4',
        txAmount: 250000,
      );

      // 11A: Clean force-kill immediately after active DB file was replaced -> cold boot completes restore cleanly
      final liveDbA = File(p.join(tempRoot.path, 'live_c4a.sqlite'));
      final stateA = await createOldLiveState(liveDbA);
      addTearDown(stateA.disposeAsync);
      final inspA = await stateA.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspA.disposeStaging);

      await expectLater(
        () => stateA.restoreFromVerifiedBackup(
          inspection: inspA,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.afterActiveDbReplaced,
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      final bootA = await createInitializedDiskState(liveDbA);
      addTearDown(bootA.disposeAsync);
      expect(bootA.status, StateStatus.ready);
      expect(
        bootA.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.completedPendingRestore,
      );
      expect(bootA.wallets.firstWhere((w) => w.id == 'w_new_c4').balance, 750000.0);
      expect(bootA.transactions.map((t) => t.id).toList(), ['tx_new_c4']);
      expectNoLeftoverRecoveryArtifacts(liveDbA);

      // 11B: Swapped DB corrupted/incomplete at crash time -> cold boot rejects corrupt DB & rolls back to old DB
      final liveDbB = File(p.join(tempRoot.path, 'live_c4b.sqlite'));
      final stateB = await createOldLiveState(liveDbB);
      addTearDown(stateB.disposeAsync);
      final inspB = await stateB.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspB.disposeStaging);

      await expectLater(
        () => stateB.restoreFromVerifiedBackup(
          inspection: inspB,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.afterActiveDbReplaced,
          beforeSimulatedCrash: (_) async {
            // Corrupt active DB file right after swap to simulate incomplete/corrupt replacement
            await liveDbB.writeAsBytes(utf8.encode('CORRUPT_DB_BYTES'), flush: true);
          },
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      final bootB = await createInitializedDiskState(liveDbB);
      addTearDown(bootB.disposeAsync);
      expect(bootB.status, StateStatus.ready);
      expect(
        bootB.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.rolledBackToOriginal,
      );
      expect(bootB.wallets.firstWhere((w) => w.id == 'w_old_live').balance, 1000000.0);
      expect(bootB.transactions.map((t) => t.id).toList(), ['tx_old_live']);
      expectNoLeftoverRecoveryArtifacts(liveDbB);
    });

    test('12. Cold-boot recovery before post-swap verification completes: validates good DB or rolls back trigger-tampered DB', () async {
      const pass = 'CrashSafePass#2026';
      final backupFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_new_c5',
        walletName: 'Dompet Baru C5',
        balance: 600000,
        txId: 'tx_new_c5',
        txAmount: 150000,
      );

      // 12A: Clean crash before verification completes -> completes verification and opens new DB
      final liveDbA = File(p.join(tempRoot.path, 'live_c5a.sqlite'));
      final stateA = await createOldLiveState(liveDbA);
      addTearDown(stateA.disposeAsync);
      final inspA = await stateA.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspA.disposeStaging);

      await expectLater(
        () => stateA.restoreFromVerifiedBackup(
          inspection: inspA,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.beforeVerificationCompletes,
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      final bootA = await createInitializedDiskState(liveDbA);
      addTearDown(bootA.disposeAsync);
      expect(bootA.status, StateStatus.ready);
      expect(
        bootA.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.completedPendingRestore,
      );
      expect(bootA.wallets.firstWhere((w) => w.id == 'w_new_c5').balance, 750000.0);
      expectNoLeftoverRecoveryArtifacts(liveDbA);

      // 12B: Crash while swapped DB lost a mandatory trigger -> cold boot detects invalid DB and restores old DB
      final liveDbB = File(p.join(tempRoot.path, 'live_c5b.sqlite'));
      final stateB = await createOldLiveState(liveDbB);
      addTearDown(stateB.disposeAsync);
      final inspB = await stateB.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspB.disposeStaging);

      await expectLater(
        () => stateB.restoreFromVerifiedBackup(
          inspection: inspB,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.beforeVerificationCompletes,
          beforeSimulatedCrash: (_) async {
            final raw = raw_sqlite.sqlite3.open(liveDbB.path);
            raw.execute('DROP TRIGGER IF EXISTS trg_block_tx_physical_delete;');
            raw.dispose();
          },
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      final bootB = await createInitializedDiskState(liveDbB);
      addTearDown(bootB.disposeAsync);
      expect(bootB.status, StateStatus.ready);
      expect(
        bootB.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.rolledBackToOriginal,
      );
      expect(bootB.wallets.firstWhere((w) => w.id == 'w_old_live').balance, 1000000.0);
      expectNoLeftoverRecoveryArtifacts(liveDbB);
    });

    test('13. Cold-boot recovery after verification succeeds before cleanup finishes cleanup cleanly and opens new DB', () async {
      const pass = 'CrashSafePass#2026';
      final backupFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_new_c6',
        walletName: 'Dompet Baru C6',
        balance: 800000,
        txId: 'tx_new_c6',
        txAmount: 200000,
      );

      final liveDb = File(p.join(tempRoot.path, 'live_c6.sqlite'));
      final liveState = await createOldLiveState(liveDb);
      addTearDown(liveState.disposeAsync);
      final inspection = await liveState.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);

      await expectLater(
        () => liveState.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.afterVerifiedBeforeCleanup,
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      // Marker at verified and rollback dir still present right after crash
      final journalFile = BackupRestoreService.journalFileForDatabase(liveDb);
      expect(journalFile.existsSync(), isTrue);
      final parsed = RestoreJournal.fromJson(
        jsonDecode(journalFile.readAsStringSync()) as Map<String, dynamic>,
      );
      expect(parsed.stage, RestoreJournalStage.verified);

      final coldBoot = await createInitializedDiskState(liveDb);
      addTearDown(coldBoot.disposeAsync);
      expect(coldBoot.status, StateStatus.ready);
      expect(
        coldBoot.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.completedPendingRestore,
      );
      expect(coldBoot.wallets.firstWhere((w) => w.id == 'w_new_c6').balance, 1000000.0);
      expect(coldBoot.transactions.map((t) => t.id).toList(), ['tx_new_c6']);
      expectNoLeftoverRecoveryArtifacts(liveDb);
    });

    test('14. Corrupt/incomplete restore marker, idempotent recovery, orphan .tmp/.swap cleanup, and double-loss fail-safe', () async {
      const pass = 'CrashSafePass#2026';
      final backupFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_new_c7',
        walletName: 'Dompet Baru C7',
        balance: 500000,
        txId: 'tx_new_c7',
        txAmount: 100000,
      );

      // 14A: Crash at afterMarkerCreated -> corrupt marker JSON + delete active DB + leave orphan .swap/.tmp files
      final liveDb = File(p.join(tempRoot.path, 'live_c7.sqlite'));
      final liveState = await createOldLiveState(liveDb);
      addTearDown(liveState.disposeAsync);
      final inspection = await liveState.inspectEncryptedBackup(
        backupFile: backupFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(inspection.disposeStaging);

      await expectLater(
        () => liveState.restoreFromVerifiedBackup(
          inspection: inspection,
          userConfirmedOverwrite: true,
          simulateCrashAt: RestoreCrashPoint.afterMarkerCreated,
        ),
        throwsA(isA<SimulatedRestoreCrashError>()),
      );

      final journalFile = BackupRestoreService.journalFileForDatabase(liveDb);
      await journalFile.writeAsString('{truncated_corrupt_json', flush: true);
      if (liveDb.existsSync()) {
        await liveDb.delete();
      }
      final staleSwap = File('${liveDb.path}.swap_99999');
      final staleTmp = File('${liveDb.path}.tmp_99999');
      await staleSwap.writeAsString('orphan', flush: true);
      await staleTmp.writeAsString('orphan', flush: true);

      // Cold boot MUST recover old DB from rollback.sqlite, remove corrupt marker and orphan temps
      final coldBoot = await createInitializedDiskState(liveDb);
      addTearDown(coldBoot.disposeAsync);
      expect(coldBoot.status, StateStatus.ready);
      expect(
        coldBoot.lastStartupRecoveryResult?.outcome,
        StartupRecoveryOutcome.rolledBackToOriginal,
      );
      expect(coldBoot.wallets.firstWhere((w) => w.id == 'w_old_live').balance, 1000000.0);
      expectNoLeftoverRecoveryArtifacts(liveDb);

      // 14B: Idempotency — calling recovery again is a safe no-op
      final secondRun = await BackupRestoreService().recoverPendingRestoreIfNeeded(liveDb);
      expect(secondRun.outcome, StartupRecoveryOutcome.noneNeeded);

      // 14C: Double failure (corrupt marker + missing active DB + missing rollback) must fail cleanly into StateStatus.error
      final deadDb = File(p.join(tempRoot.path, 'dead_no_rollback.sqlite'));
      final deadJournal = BackupRestoreService.journalFileForDatabase(deadDb);
      await deadJournal.writeAsString('{"version":1,"broken":true}', flush: true);

      final failingState = RinariState(
        databaseExecutorFactory: () => NativeDatabase(deadDb),
        databaseFileProvider: () async => deadDb,
      );
      addTearDown(failingState.disposeAsync);
      await failingState.initialize();

      expect(failingState.status, StateStatus.error);
      expect(failingState.hasError, isTrue);
      expect(
        failingState.initializationError,
        isA<BackupRestoreException>().having(
          (e) => e.code,
          'code',
          BackupErrorCode.restoreRecoveryFailed,
        ),
      );
      expect(deadJournal.existsSync(), isTrue);
    });

    Future<File> writeSyntheticContainerFile(
      String name,
      Map<String, dynamic> headerMap, {
      int fakeCipherLen = 32,
      int? spoofedHeaderLen,
    }) async {
      final headerBytes = utf8.encode(jsonEncode(headerMap));
      final magicBytes = utf8.encode(BackupRestoreService.kMagic);
      final lenData = ByteData(4)
        ..setUint32(0, spoofedHeaderLen ?? headerBytes.length, Endian.big);
      final builder = BytesBuilder(copy: false)
        ..add(magicBytes)
        ..add(lenData.buffer.asUint8List())
        ..add(headerBytes)
        ..add(Uint8List(fakeCipherLen + BackupRestoreService.kMacLength));
      final f = File(p.join(tempRoot.path, name));
      await f.writeAsBytes(builder.toBytes(), flush: true);
      return f;
    }

    Map<String, dynamic> validSyntheticHeader({int? kdfIterations}) => {
          'formatVersion': BackupRestoreService.kFormatVersion,
          'kdf': BackupRestoreService.kKdfAlgorithm,
          'kdfIterations': kdfIterations ?? BackupRestoreService.kDefaultKdfIterations,
          'saltB64': base64Encode(Uint8List(BackupRestoreService.kSaltLength)),
          'cipher': BackupRestoreService.kCipherAlgorithm,
          'nonceB64': base64Encode(Uint8List(BackupRestoreService.kNonceLength)),
          'payloadSha256': List.filled(64, 'a').join(),
          'schemaVersion': 3,
          'createdAtUtc': DateTime.now().toUtc().toIso8601String(),
          'journalCount': 1,
          'walletCount': 1,
          'transactionCount': 0,
        };

    test('15. SEC-H-03: Rejects KDF iterations below min, above max, and extreme values immediately without running PBKDF2', () async {
      final service = BackupRestoreService();
      const pass = 'StrongSecurityPass12!';
      final fakePayload = Uint8List.fromList(utf8.encode('SQLite format 3\u0000stub'));
      final fakeSha = await service.computeSha256Hex(fakePayload);

      // Below minimum in encryptSnapshotBytes
      await expectLater(
        () => service.encryptSnapshotBytes(
          sqliteBytes: fakePayload,
          passphrase: pass,
          payloadSha256: fakeSha,
          schemaVersion: 3,
          createdAtUtc: DateTime.now().toUtc(),
          journalCount: 1,
          walletCount: 1,
          transactionCount: 0,
          kdfIterations: BackupRestoreService.kMinKdfIterations - 1,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.invalidBackupFormat,
          ),
        ),
      );

      // Above maximum in encryptSnapshotBytes
      await expectLater(
        () => service.encryptSnapshotBytes(
          sqliteBytes: fakePayload,
          passphrase: pass,
          payloadSha256: fakeSha,
          schemaVersion: 3,
          createdAtUtc: DateTime.now().toUtc(),
          journalCount: 1,
          walletCount: 1,
          transactionCount: 0,
          kdfIterations: BackupRestoreService.kMaxKdfIterations + 1,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.invalidBackupFormat,
          ),
        ),
      );

      // Crafted backup headers for below-min, above-max, and extreme 2^31-1 iterations
      for (final badIter in [
        BackupRestoreService.kMinKdfIterations - 1,
        BackupRestoreService.kMaxKdfIterations + 1,
        2147483647,
      ]) {
        final badFile = await writeSyntheticContainerFile(
          'bad_iter_$badIter.rinari',
          validSyntheticHeader(kdfIterations: badIter),
        );
        final sw = Stopwatch()..start();
        await expectLater(
          () => service.inspectBackupFile(
            backupFile: badFile,
            passphrase: pass,
            workingRootDir: tempRoot,
          ),
          throwsA(
            isA<BackupRestoreException>().having(
              (e) => e.code,
              'code',
              BackupErrorCode.invalidBackupFormat,
            ),
          ),
        );
        sw.stop();
        // Proof that PBKDF2 was never invoked for invalid/extreme header iteration counts
        expect(sw.elapsedMilliseconds, lessThan(500));
      }
    });

    test('16. SEC-H-03: Rejects oversized, empty, tiny, bad-magic, huge-header, and truncated backup files before full read', () async {
      final service = BackupRestoreService();
      const pass = 'StrongSecurityPass12!';

      // A. Oversized file (> kMaxBackupFileBytes) rejected immediately without readAsBytes/OOM
      final giantFile = File(p.join(tempRoot.path, 'giant.rinari'));
      final raf = await giantFile.open(mode: FileMode.write);
      await raf.truncate(BackupRestoreService.kMaxBackupFileBytes + 1);
      await raf.close();

      final sw = Stopwatch()..start();
      await expectLater(
        () => service.inspectBackupFile(
          backupFile: giantFile,
          passphrase: pass,
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            BackupErrorCode.invalidBackupFormat,
          ),
        ),
      );
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(500));

      // B. Empty file
      final emptyFile = File(p.join(tempRoot.path, 'empty.rinari'));
      await emptyFile.writeAsBytes(const [], flush: true);
      await expectLater(
        () => service.inspectBackupFile(
          backupFile: emptyFile,
          passphrase: pass,
          workingRootDir: tempRoot,
        ),
        throwsA(isA<BackupRestoreException>().having((e) => e.code, 'code', BackupErrorCode.invalidBackupFormat)),
      );

      // C. Too small file
      final tinyFile = File(p.join(tempRoot.path, 'tiny.rinari'));
      await tinyFile.writeAsBytes(utf8.encode('RINARIBAK001'), flush: true);
      await expectLater(
        () => service.inspectBackupFile(
          backupFile: tinyFile,
          passphrase: pass,
          workingRootDir: tempRoot,
        ),
        throwsA(isA<BackupRestoreException>().having((e) => e.code, 'code', BackupErrorCode.invalidBackupFormat)),
      );

      // D. Invalid magic prefix (even if large enough)
      final badMagicFile = File(p.join(tempRoot.path, 'bad_magic.rinari'));
      await badMagicFile.writeAsBytes(Uint8List(512)..setAll(0, utf8.encode('NOTRINARIBAK')), flush: true);
      await expectLater(
        () => service.inspectBackupFile(
          backupFile: badMagicFile,
          passphrase: pass,
          workingRootDir: tempRoot,
        ),
        throwsA(isA<BackupRestoreException>().having((e) => e.code, 'code', BackupErrorCode.invalidBackupFormat)),
      );

      // E. Oversized headerLen (> kMaxHeaderLength) & inconsistent headerLen (> file payload bounds)
      final hugeHeaderFile = await writeSyntheticContainerFile(
        'huge_header.rinari',
        validSyntheticHeader(),
        spoofedHeaderLen: BackupRestoreService.kMaxHeaderLength + 1,
      );
      await expectLater(
        () => service.inspectBackupFile(
          backupFile: hugeHeaderFile,
          passphrase: pass,
          workingRootDir: tempRoot,
        ),
        throwsA(isA<BackupRestoreException>().having((e) => e.code, 'code', BackupErrorCode.invalidBackupFormat)),
      );

      final inconsistentLenFile = await writeSyntheticContainerFile(
        'inconsistent_len.rinari',
        validSyntheticHeader(),
        fakeCipherLen: 16,
        spoofedHeaderLen: 5000,
      );
      await expectLater(
        () => service.inspectBackupFile(
          backupFile: inconsistentLenFile,
          passphrase: pass,
          workingRootDir: tempRoot,
        ),
        throwsA(isA<BackupRestoreException>().having((e) => e.code, 'code', BackupErrorCode.invalidBackupFormat)),
      );
    });

    test('17. SEC-H-03: Truncated valid backup is rejected cleanly while intact backup and active DB remain unaffected', () async {
      const pass = 'StrongSecurityPass12!';
      final dbFile = File(p.join(tempRoot.path, 'sec_h03_live.sqlite'));
      final state = await createOldLiveState(dbFile);
      addTearDown(state.disposeAsync);

      final validFile = await buildEncryptedSourceBackup(
        tempRoot,
        passphrase: pass,
        walletId: 'w_sec_valid',
        walletName: 'Dompet Valid Security',
        balance: 400000,
        txId: 'tx_sec_valid',
        txAmount: 100000,
      );

      // Truncate valid container to cut off ciphertext/MAC
      final fullBytes = await validFile.readAsBytes();
      final truncatedFile = File(p.join(tempRoot.path, 'truncated_valid.rinari'));
      await truncatedFile.writeAsBytes(
        fullBytes.sublist(0, fullBytes.length - BackupRestoreService.kMacLength - 8),
        flush: true,
      );

      await expectLater(
        () => state.inspectEncryptedBackup(
          backupFile: truncatedFile,
          passphrase: pass,
          workingRootDir: tempRoot,
        ),
        throwsA(
          isA<BackupRestoreException>().having(
            (e) => e.code,
            'code',
            anyOf(
              BackupErrorCode.invalidBackupFormat,
              BackupErrorCode.decryptionOrTamperFailed,
            ),
          ),
        ),
      );

      // Active DB remains 100% untouched
      expect(state.wallets.firstWhere((w) => w.id == 'w_old_live').balance, 1000000.0);

      // Valid backup still restores cleanly via isolate PBKDF2
      final validInspection = await state.inspectEncryptedBackup(
        backupFile: validFile,
        passphrase: pass,
        workingRootDir: tempRoot,
      );
      addTearDown(validInspection.disposeStaging);

      await state.restoreFromVerifiedBackup(
        inspection: validInspection,
        userConfirmedOverwrite: true,
      );
      expect(state.wallets.firstWhere((w) => w.id == 'w_sec_valid').balance, 500000.0);
    });
  });
}
