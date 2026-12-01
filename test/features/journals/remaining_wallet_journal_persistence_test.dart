import 'dart:async';
import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/features/journals/journal_management_screen.dart';

class _ControlledWalletRepository extends DriftWalletRepository {
  Completer<void>? pendingArchive;
  bool shouldFailArchive = false;
  int archiveCalls = 0;

  _ControlledWalletRepository(super.db);

  @override
  Future<void> archiveWallet(String id) async {
    archiveCalls++;
    if (pendingArchive != null) {
      await pendingArchive!.future;
    }
    if (shouldFailArchive) {
      throw StateError('SIMULATED_WALLET_ARCHIVE_FAILURE');
    }
    return super.archiveWallet(id);
  }
}

class _ControlledJournalRepository extends DriftJournalRepository {
  Completer<void>? pendingUpdate;
  Completer<void>? pendingArchive;
  Completer<void>? pendingUnarchive;
  bool shouldFailUpdate = false;
  bool shouldFailArchive = false;
  bool shouldFailUnarchive = false;
  int updateCalls = 0;
  int archiveCalls = 0;
  int unarchiveCalls = 0;

  _ControlledJournalRepository(super.db);

  @override
  Future<void> updateJournal(JournalContext journal) async {
    updateCalls++;
    if (pendingUpdate != null) {
      await pendingUpdate!.future;
    }
    if (shouldFailUpdate) {
      throw StateError('SIMULATED_JOURNAL_RENAME_FAILURE');
    }
    return super.updateJournal(journal);
  }

  @override
  Future<void> archiveJournal(String id) async {
    archiveCalls++;
    if (pendingArchive != null) {
      await pendingArchive!.future;
    }
    if (shouldFailArchive) {
      throw StateError('SIMULATED_JOURNAL_ARCHIVE_FAILURE');
    }
    return super.archiveJournal(id);
  }

  @override
  Future<void> unarchiveJournal(String id) async {
    unarchiveCalls++;
    if (pendingUnarchive != null) {
      await pendingUnarchive!.future;
    }
    if (shouldFailUnarchive) {
      throw StateError('SIMULATED_JOURNAL_UNARCHIVE_FAILURE');
    }
    return super.unarchiveJournal(id);
  }
}

Future<void> _seedWalletAndTx(RinariState state) async {
  const wallet1 = Wallet(
    id: 'w_primary',
    journalId: 'journal_default',
    name: 'Dompet Utama',
    type: WalletType.cash,
    balance: 500000,
    currency: 'IDR',
  );
  const wallet2 = Wallet(
    id: 'w_secondary',
    journalId: 'journal_default',
    name: 'Dompet Cadangan',
    type: WalletType.bank,
    balance: 250000,
    currency: 'IDR',
  );
  await state.addWallet(wallet1);
  await state.addWallet(wallet2);

  await state.addTransaction(
    TransactionItem(
      id: 'tx_intact_1',
      description: 'Belanja Rutin',
      amount: 50000,
      type: TransactionType.expense,
      categoryId: 'food',
      walletId: 'w_primary',
      journalId: 'journal_default',
      timestamp: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('Step 3.5.6.19.2 — Wallet & Journal Persistence Repair Tests', () {
    test('1 & 16. Wallet archive persists across DB close/reopen restart while preserving intact records', () async {
      final tempDir = await Directory.systemTemp.createTemp('rinari_wallet_archive_restart_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/rinari_test.sqlite');

      // Session 1: initialize, create 2 wallets + transaction, archive default wallet
      final db1 = RinariDatabase(NativeDatabase(dbFile));
      final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db1));
      await state1.initialize();
      await _seedWalletAndTx(state1);
      state1.setDefaultWallet('w_primary');

      await state1.archiveWallet('w_primary');
      expect(state1.activeWallets.any((w) => w.id == 'w_primary'), isFalse);
      expect(state1.defaultWalletId, 'w_secondary');

      state1.dispose();
      await db1.close();

      // Session 2: reopen SQLite file and verify persistence
      final db2 = RinariDatabase(NativeDatabase(dbFile));
      addTearDown(() async => await db2.close());
      final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db2));
      await state2.initialize();
      addTearDown(state2.dispose);

      final persistedPrimary = state2.allWalletsGlobal.firstWhere((w) => w.id == 'w_primary');
      final persistedSecondary = state2.allWalletsGlobal.firstWhere((w) => w.id == 'w_secondary');
      expect(persistedPrimary.isArchived, isTrue);
      expect(persistedPrimary.balance, 450000);
      expect(persistedSecondary.isArchived, isFalse);
      expect(state2.activeWallets.map((w) => w.id), ['w_secondary']);
      expect(state2.defaultWalletId, 'w_secondary');
      expect(state2.transactions.any((t) => t.id == 'tx_intact_1'), isTrue);
    });

    test('2. Wallet archive awaits DB persistence and failure leaves RAM completely unchanged', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledWallets = _ControlledWalletRepository(db);
      final state = RinariState(
        repositories: RinariRepositories(db: db, wallets: controlledWallets),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await _seedWalletAndTx(state);
      state.setDefaultWallet('w_primary');

      // Pending write should NOT mutate RAM prematurely
      final completer = Completer<void>();
      controlledWallets.pendingArchive = completer;
      var notifyCount = 0;
      state.addListener(() => notifyCount++);

      final archiveFuture = state.archiveWallet('w_primary');
      await pumpEventQueue();
      expect(state.activeWallets.any((w) => w.id == 'w_primary'), isTrue);
      expect(state.defaultWalletId, 'w_primary');
      expect(notifyCount, 0);

      // Trigger failure
      controlledWallets.shouldFailArchive = true;
      completer.complete();
      await expectLater(archiveFuture, throwsStateError);

      expect(state.activeWallets.any((w) => w.id == 'w_primary'), isTrue);
      expect(state.defaultWalletId, 'w_primary');
      expect(notifyCount, 0);

      // Retry succeeds and updates state
      controlledWallets.pendingArchive = null;
      controlledWallets.shouldFailArchive = false;
      await state.archiveWallet('w_primary');

      expect(state.activeWallets.any((w) => w.id == 'w_primary'), isFalse);
      expect(state.defaultWalletId, 'w_secondary');
      expect(notifyCount, 1);

      // Duplicate archive call on already archived wallet is ignored cleanly
      final callsBeforeDup = controlledWallets.archiveCalls;
      await state.archiveWallet('w_primary');
      expect(controlledWallets.archiveCalls, callsBeforeDup);
    });

    test('3, 5, 6, 7, 8, 10, 11, 16. Journal rename, archive, active fallback, and post-restart unarchive persist across DB close/reopen', () async {
      final tempDir = await Directory.systemTemp.createTemp('rinari_journal_lifecycle_restart_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/rinari_journal.sqlite');

      // Session 1: seed default data, create second journal, rename it, then archive while active
      final db1 = RinariDatabase(NativeDatabase(dbFile));
      final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db1));
      await state1.initialize();
      await _seedWalletAndTx(state1);

      const bizJournal = JournalContext(
        id: 'j_bisnis',
        name: 'Bisnis Awal',
        description: 'Deskripsi awal',
        icon: Icons.storefront_outlined,
      );
      await state1.createJournal(bizJournal);
      expect(state1.activeJournalId, 'j_bisnis');

      await state1.renameJournal('j_bisnis', 'Bisnis Maju', description: 'Deskripsi baru');
      expect(
        state1.activeJournals.firstWhere((j) => j.id == 'j_bisnis').name,
        'Bisnis Maju',
      );

      await state1.archiveJournal('j_bisnis');
      // Active journal selection switches safely to a non-archived journal
      expect(state1.activeJournalId, 'journal_default');
      expect(state1.activeJournal?.isArchived, isFalse);
      expect(state1.activeJournals.any((j) => j.id == 'j_bisnis'), isFalse);
      expect(state1.archivedJournals.any((j) => j.id == 'j_bisnis'), isTrue);

      state1.dispose();
      await db1.close();

      // Session 2 (app restart): verify renamed archived journal hydrates in archivedJournals ONLY
      final db2 = RinariDatabase(NativeDatabase(dbFile));
      final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db2));
      await state2.initialize();

      expect(state2.activeJournals.any((j) => j.id == 'j_bisnis'), isFalse);
      expect(state2.journals.any((j) => j.id == 'j_bisnis'), isFalse);
      expect(state2.archivedJournals.any((j) => j.id == 'j_bisnis'), isTrue);
      final archivedBiz = state2.archivedJournals.firstWhere((j) => j.id == 'j_bisnis');
      expect(archivedBiz.name, 'Bisnis Maju');
      expect(archivedBiz.description, 'Deskripsi baru');
      expect(state2.activeJournalId, 'journal_default');
      expect(state2.activeJournal?.isArchived, isFalse);

      // Attempting setActiveJournal on an archived journal is ignored
      state2.setActiveJournal('j_bisnis');
      expect(state2.activeJournalId, 'journal_default');

      // Existing wallet & tx on default journal remain intact
      expect(state2.wallets.any((w) => w.id == 'w_primary'), isTrue);
      expect(state2.transactions.any((t) => t.id == 'tx_intact_1'), isTrue);

      // Unarchive after restart
      await state2.unarchiveJournal('j_bisnis');
      expect(state2.archivedJournals.any((j) => j.id == 'j_bisnis'), isFalse);
      expect(state2.activeJournals.any((j) => j.id == 'j_bisnis'), isTrue);
      // Unarchiving does not unexpectedly switch active journal
      expect(state2.activeJournalId, 'journal_default');

      state2.dispose();
      await db2.close();

      // Session 3 (second restart): verify unarchive persisted permanently
      final db3 = RinariDatabase(NativeDatabase(dbFile));
      addTearDown(() async => await db3.close());
      final state3 = RinariState(repositories: RinariRepositories.fromDatabase(db3));
      await state3.initialize();
      addTearDown(state3.dispose);

      expect(state3.activeJournals.any((j) => j.id == 'j_bisnis'), isTrue);
      expect(state3.archivedJournals.any((j) => j.id == 'j_bisnis'), isFalse);
      expect(
        state3.activeJournals.firstWhere((j) => j.id == 'j_bisnis').name,
        'Bisnis Maju',
      );
    });

    test('4 & 9. Journal rename, archive, and unarchive DB failures leave RAM completely unchanged', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledJournals = _ControlledJournalRepository(db);
      final state = RinariState(
        repositories: RinariRepositories(db: db, journals: controlledJournals),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await state.createJournal(
        const JournalContext(
          id: 'j_fail_test',
          name: 'Nama Awal',
          description: 'Ket Awal',
          icon: Icons.book_outlined,
        ),
      );

      // 1. Rename DB failure -> RAM must keep 'Nama Awal'
      final renameCompleter = Completer<void>();
      controlledJournals.pendingUpdate = renameCompleter;
      final renameFuture = state.renameJournal('j_fail_test', 'Nama Palsu', description: 'Ket Palsu');
      await pumpEventQueue();
      expect(state.journals.firstWhere((j) => j.id == 'j_fail_test').name, 'Nama Awal');

      controlledJournals.shouldFailUpdate = true;
      renameCompleter.complete();
      await expectLater(renameFuture, throwsStateError);
      expect(state.journals.firstWhere((j) => j.id == 'j_fail_test').name, 'Nama Awal');
      expect(state.journals.firstWhere((j) => j.id == 'j_fail_test').description, 'Ket Awal');

      // 2. Archive DB failure -> RAM keeps j_fail_test active and non-archived
      controlledJournals.pendingUpdate = null;
      controlledJournals.shouldFailUpdate = false;
      controlledJournals.shouldFailArchive = true;
      await expectLater(state.archiveJournal('j_fail_test'), throwsStateError);
      expect(state.activeJournals.any((j) => j.id == 'j_fail_test'), isTrue);
      expect(state.archivedJournals.any((j) => j.id == 'j_fail_test'), isFalse);
      expect(state.activeJournalId, 'j_fail_test');

      // Actually archive, then fail unarchive -> RAM keeps j_fail_test archived
      controlledJournals.shouldFailArchive = false;
      await state.archiveJournal('j_fail_test');
      expect(state.archivedJournals.any((j) => j.id == 'j_fail_test'), isTrue);

      controlledJournals.shouldFailUnarchive = true;
      await expectLater(state.unarchiveJournal('j_fail_test'), throwsStateError);
      expect(state.archivedJournals.any((j) => j.id == 'j_fail_test'), isTrue);
      expect(state.activeJournals.any((j) => j.id == 'j_fail_test'), isFalse);
    });
  });

  group('Step 3.5.6.19.2 — Journal Management UI Async Persistence & Double-Tap Tests', () {
    testWidgets('12 & 15. Rename UI waits for DB completion, blocks double-tap, handles error and retry', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledJournals = _ControlledJournalRepository(db);
      final state = RinariState(
        repositories: RinariRepositories(db: db, journals: controlledJournals),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await state.createJournal(
        const JournalContext(
          id: 'j_ui_rename',
          name: 'Usaha Lama',
          description: 'Desc lama',
          icon: Icons.book_outlined,
        ),
      );

      await tester.pumpWidget(MaterialApp(home: JournalManagementScreen(state: state)));
      await tester.pumpAndSettle();

      // Open PopupMenu for Usaha Lama (second journal item)
      await tester.tap(find.byType(PopupMenuButton<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ubah Nama & Deskripsi'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Usaha Baru');

      // Hold DB write pending and test failure first
      final completer = Completer<void>();
      controlledJournals.pendingUpdate = completer;
      controlledJournals.shouldFailUpdate = true;

      await tester.tap(find.text('Simpan'));
      await tester.pump();

      // Dialog remains open with spinner, second tap ignored
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('Jurnal diubah menjadi'), findsNothing);
      await tester.tap(find.byType(ElevatedButton).last);
      await tester.pump();
      expect(controlledJournals.updateCalls, 1);

      // Fail write -> dialog stays open with error message
      completer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Gagal mengubah nama jurnal'), findsOneWidget);
      expect(state.journals.firstWhere((j) => j.id == 'j_ui_rename').name, 'Usaha Lama');

      // Retry cleanly -> waits for new completer before popping & showing SnackBar
      final retryCompleter = Completer<void>();
      controlledJournals.pendingUpdate = retryCompleter;
      controlledJournals.shouldFailUpdate = false;

      await tester.tap(find.text('Simpan'));
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Jurnal diubah menjadi'), findsNothing);

      retryCompleter.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Jurnal diubah menjadi "Usaha Baru"'), findsOneWidget);
      expect(state.journals.firstWhere((j) => j.id == 'j_ui_rename').name, 'Usaha Baru');
    });

    testWidgets('13 & 15. Archive UI waits for DB completion before closing or showing success and prevents double-tap', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledJournals = _ControlledJournalRepository(db);
      final state = RinariState(
        repositories: RinariRepositories(db: db, journals: controlledJournals),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await state.createJournal(
        const JournalContext(
          id: 'j_ui_archive',
          name: 'Liburan Bali',
          description: 'Trip',
          icon: Icons.flight_takeoff_outlined,
        ),
      );

      await tester.pumpWidget(MaterialApp(home: JournalManagementScreen(state: state)));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PopupMenuButton<String>).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Arsipkan Jurnal'));
      await tester.pumpAndSettle();

      // Hold archive pending and fail first attempt
      final failCompleter = Completer<void>();
      controlledJournals.pendingArchive = failCompleter;
      controlledJournals.shouldFailArchive = true;

      await tester.tap(find.widgetWithText(ElevatedButton, 'Arsipkan'));
      await tester.pump();

      // Dialog stays open, spinner shown, no premature SnackBar, double-tap blocked
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('berhasil diarsipkan'), findsNothing);
      await tester.tap(find.byType(ElevatedButton).last);
      await tester.pump();
      expect(controlledJournals.archiveCalls, 1);

      failCompleter.complete();
      await tester.pumpAndSettle();

      // Failure keeps dialog open with error feedback and leaves journal active
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Gagal mengarsipkan jurnal'), findsOneWidget);
      expect(state.activeJournals.any((j) => j.id == 'j_ui_archive'), isTrue);

      // Retry succeeds and closes dialog only after completion
      final okCompleter = Completer<void>();
      controlledJournals.pendingArchive = okCompleter;
      controlledJournals.shouldFailArchive = false;

      await tester.tap(find.widgetWithText(ElevatedButton, 'Arsipkan'));
      await tester.pump();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('berhasil diarsipkan'), findsNothing);

      okCompleter.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.textContaining('Jurnal "Liburan Bali" berhasil diarsipkan'), findsOneWidget);
      expect(state.archivedJournals.any((j) => j.id == 'j_ui_archive'), isTrue);
    });

    testWidgets('14 & 15. Unarchive UI waits for DB completion before showing success, handles errors, and prevents double-tap', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final controlledJournals = _ControlledJournalRepository(db);
      final state = RinariState(
        repositories: RinariRepositories(db: db, journals: controlledJournals),
      );
      await state.initialize();
      addTearDown(state.dispose);

      await state.createJournal(
        const JournalContext(
          id: 'j_ui_unarchive',
          name: 'Proyek Selesai',
          description: 'Arsip',
          icon: Icons.work_outline,
        ),
      );
      await state.archiveJournal('j_ui_unarchive');

      await tester.pumpWidget(MaterialApp(home: JournalManagementScreen(state: state)));
      await tester.pumpAndSettle();

      // First test DB failure leaves journal archived and shows error SnackBar
      final failCompleter = Completer<void>();
      controlledJournals.pendingUnarchive = failCompleter;
      controlledJournals.shouldFailUnarchive = true;

      await tester.tap(find.text('Aktifkan'));
      await tester.pump();

      // Progress indicator visible, no premature success message, second tap ignored
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('telah diaktifkan kembali'), findsNothing);
      await tester.tap(find.text('Aktifkan'));
      await tester.pump();
      expect(controlledJournals.unarchiveCalls, 1);

      failCompleter.complete();
      await tester.pumpAndSettle();

      expect(find.textContaining('Gagal mengaktifkan kembali jurnal'), findsOneWidget);
      expect(state.archivedJournals.any((j) => j.id == 'j_ui_unarchive'), isTrue);

      // Clear SnackBar & retry cleanly
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).clearSnackBars();
      await tester.pumpAndSettle();

      final okCompleter = Completer<void>();
      controlledJournals.pendingUnarchive = okCompleter;
      controlledJournals.shouldFailUnarchive = false;

      await tester.tap(find.text('Aktifkan'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.textContaining('telah diaktifkan kembali'), findsNothing);

      okCompleter.complete();
      await tester.pumpAndSettle();

      expect(find.textContaining('Jurnal "Proyek Selesai" telah diaktifkan kembali'), findsOneWidget);
      expect(state.archivedJournals.any((j) => j.id == 'j_ui_unarchive'), isFalse);
      expect(state.activeJournals.any((j) => j.id == 'j_ui_unarchive'), isTrue);
    });
  });
}
