import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/features/journals/journal_management_screen.dart';
import 'package:rinari_app/features/wallets/wallets_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  const baseEpoch = 1715000000000;

  group('RINARI Step 3.5.6.4: Journal UI & Reconciliation Experience Test Suite', () {
    late RinariDatabase db;
    late RinariRepositories repos;
    late RinariState state;

    setUp(() async {
      db = RinariDatabase(NativeDatabase.memory());
      repos = RinariRepositories(db: db);
      state = RinariState(
        repositories: repos,
        databaseExecutor: NativeDatabase.memory(),
      );
      await state.initialize();
    });

    tearDown(() async {
      state.dispose();
      await repos.dispose();
      await db.close();
    });

    // ========================================================================
    // 1. Journal Management: Dynamic Multi-Journal & Clean Slate
    // ========================================================================
    group('1. Journal Management & Lifecycle', () {
      test('Initial default journal is created as Personal with clean state', () {
        expect(state.journals.length, equals(1));
        final defaultJ = state.journals.first;
        expect(defaultJ.id, equals('journal_default'));
        expect(defaultJ.name, equals('Personal'));
        expect(defaultJ.isDefault, isTrue);
        expect(state.activeJournalId, equals('journal_default'));
      });

      test('Create new journal starts with 0 wallets, 0 transactions, 0 balance', () async {
        const coffeeJournal = JournalContext(
          id: 'j_kopi_senja',
          name: 'Usaha Kedai Kopi',
          description: 'Pencatatan modal dan omset harian kedai kopi',
          icon: Icons.coffee_outlined,
        );

        await state.createJournal(coffeeJournal);

        expect(state.activeJournalId, equals('j_kopi_senja'));
        expect(state.activeWallets.isEmpty, isTrue);
        expect(state.activeJournalTransactions.isEmpty, isTrue);
        expect(state.totalBalance, equals(0.0));
        expect(state.balancesByCurrency.isEmpty, isTrue);
      });

      test('Rename default journal (Personal -> Keuangan Pribadi)', () async {
        await state.renameJournal(
          'journal_default',
          'Keuangan Pribadi',
          description: 'Catatan pengeluaran harian dan keluarga',
        );

        final updated = state.journals.firstWhere((j) => j.id == 'journal_default');
        expect(updated.name, equals('Keuangan Pribadi'));
        expect(updated.description, equals('Catatan pengeluaran harian dan keluarga'));
        expect(updated.isDefault, isTrue);
      });

      test('Archival and Unarchival of non-default journals', () async {
        const tripJournal = JournalContext(
          id: 'j_trip_bali',
          name: 'Liburan Bali',
          description: 'Anggaran trip liburan',
          icon: Icons.flight_takeoff_outlined,
        );
        await state.createJournal(tripJournal);

        // Active journals should include Bali
        expect(state.journals.any((j) => j.id == 'j_trip_bali'), isTrue);
        expect(state.archivedJournals.any((j) => j.id == 'j_trip_bali'), isFalse);

        // Archive Bali
        await state.archiveJournal('j_trip_bali');
        expect(state.journals.any((j) => j.id == 'j_trip_bali'), isFalse);
        expect(state.archivedJournals.any((j) => j.id == 'j_trip_bali'), isTrue);

        // Unarchive Bali
        await state.unarchiveJournal('j_trip_bali');
        expect(state.journals.any((j) => j.id == 'j_trip_bali'), isTrue);
        expect(state.archivedJournals.any((j) => j.id == 'j_trip_bali'), isFalse);
      });

      test('Forbid archiving default journal', () async {
        expect(
          () => state.archiveJournal('journal_default'),
          throwsA(isA<StateError>()),
        );
      });
    });

    // ========================================================================
    // 2. Wallet Management: 4 Types & Active Journal Scoping
    // ========================================================================
    group('2. Wallet Management & 4 Types', () {
      test('Create 4 wallet types (Cash, Bank, E-Wallet, Savings) scoped to active journal', () async {
        final wCash = Wallet(
          id: 'w_cash_1',
          journalId: state.activeJournalId,
          name: 'Dompet Tunai Fisik',
          type: WalletType.cash,
          currency: 'IDR',
          balance: 0.0,
        );
        final wBank = Wallet(
          id: 'w_bank_1',
          journalId: state.activeJournalId,
          name: 'Rekening BCA',
          type: WalletType.bank,
          currency: 'IDR',
          balance: 0.0,
        );
        final wEwallet = Wallet(
          id: 'w_ewallet_1',
          journalId: state.activeJournalId,
          name: 'GoPay Saldo',
          type: WalletType.ewallet,
          currency: 'IDR',
          balance: 0.0,
        );
        final wSavings = Wallet(
          id: 'w_savings_1',
          journalId: state.activeJournalId,
          name: 'Deposito Tabungan',
          type: WalletType.savings,
          currency: 'IDR',
          balance: 0.0,
        );

        await state.addWallet(wCash);
        await state.addWallet(wBank);
        await state.addWallet(wEwallet);
        await state.addWallet(wSavings);

        expect(state.activeWallets.length, equals(4));
        expect(state.activeWallets.map((w) => w.type).toSet(), equals({
          WalletType.cash,
          WalletType.bank,
          WalletType.ewallet,
          WalletType.savings,
        }));
      });
    });

    // ========================================================================
    // 3. Pending Wallet Reconciliation & Liquidity Isolation
    // ========================================================================
    group('3. Pending Wallet Reconciliation & Liquidity Isolation', () {
      test('Ambiguous wallet is excluded from total liquidity before reconciliation', () async {
        // Manually insert an ambiguous wallet directly in database with PENDING_USER_RESOLUTION
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_ambiguous_bca', 'journal_default', 'BCA Lama Ambigu', 'BANK', 'IDR', 5000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        // Add a normal resolved wallet
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_clear_cash', 'journal_default', 'Kas Pasti', 'CASH', 'IDR', 1000000, 0, 'RESOLVED', $baseEpoch, $baseEpoch);
        ''');

        // Reload state from database
        final allWallets = await repos.wallets.getAllWallets(includeArchived: false);
        expect(allWallets.length, equals(2));

        final pendingW = allWallets.firstWhere((w) => w.id == 'w_ambiguous_bca');
        expect(pendingW.isPendingReconciliation, isTrue);

        // Initialize a new state to verify memory getters
        final testState = RinariState(repositories: repos, databaseExecutor: NativeDatabase.memory());
        await testState.initialize();

        expect(testState.hasPendingReconciliation, isTrue);
        expect(testState.pendingReconciliationWallets.length, equals(1));
        expect(testState.pendingReconciliationWallets.first.id, equals('w_ambiguous_bca'));

        // CRITICAL CHECK: Total balance MUST ONLY BE 1,000,000 (from Kas Pasti), NOT 6,000,000!
        // The 5,000,000 ambiguous balance is strictly excluded!
        expect(testState.totalBalance, equals(1000000.0));
        expect(testState.balancesByCurrency['IDR'], equals(1000000));
        testState.dispose();
      });

      test('Reconciliation Option A: Single Owner Assignment', () async {
        // Insert ambiguous wallet with initial balance 5,000,000
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_opt_a', 'journal_default', 'Tabungan Ambigu', 'BANK', 'IDR', 5000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        final testState = RinariState(repositories: repos, databaseExecutor: NativeDatabase.memory());
        await testState.initialize();
        expect(testState.hasPendingReconciliation, isTrue);

        // Execute single owner allocation: 100% to journal_default
        await testState.reconcileWallet(
          walletId: 'w_opt_a',
          initialBalanceByJournal: {'journal_default': 5000000},
        );

        // After reconciliation, wallet is RESOLVED
        expect(testState.hasPendingReconciliation, isFalse);
        final reconciledWallet = testState.activeWallets.firstWhere((w) => w.id == 'w_opt_a');
        expect(reconciledWallet.isPendingReconciliation, isFalse);
        expect(reconciledWallet.isResolved, isTrue);

        // Now the 5,000,000 balance enters liquidity!
        expect(testState.totalBalance, equals(5000000.0));
        testState.dispose();
      });

      test('Reconciliation Option B: Split across multiple journals with companion wallet & tx re-point', () async {
        // 1. Create a second journal: Bisnis
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_bisnis', 'Bisnis Sampingan', 0, 0, $baseEpoch, $baseEpoch);
        ''');

        // Create categories for both journals
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, is_default, created_at, updated_at)
          VALUES ('cat_p', 'journal_default', 'Makan', 'EXPENSE', 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, is_default, created_at, updated_at)
          VALUES ('cat_b', 'j_bisnis', 'Operasional', 'EXPENSE', 0, $baseEpoch, $baseEpoch);
        ''');

        // 2. Insert ambiguous wallet with initial balance 10,000,000
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_split', 'journal_default', 'Rekening Mandiri Bersama', 'BANK', 'IDR', 10000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        // 3. Insert historical transactions:
        // tx1 in journal_default using w_split (Personal expense: 1,000,000)
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_pers_split', 'w_split', 'journal_default', 'cat_p', 'EXPENSE', 1000000, 1000000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Belanja Dapur', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');

        // tx2 in j_bisnis historically referencing w_split (Business expense: 2,000,000)
        // Temporarily disable trigger 36 during test setup to emulate legacy migration data
        await db.customStatement('DROP TRIGGER trg_validate_tx_wallet_journal_insert;');
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_biz_split', 'w_split', 'j_bisnis', 'cat_b', 'EXPENSE', 2000000, 2000000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Iklan Bisnis', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');
        // Re-enable trigger
        await db.customStatement('''
          CREATE TRIGGER trg_validate_tx_wallet_journal_insert
          BEFORE INSERT ON transactions
          FOR EACH ROW
          WHEN NEW.wallet_id IS NOT NULL AND NEW.is_deleted = 0
          BEGIN
            SELECT CASE
              WHEN (SELECT journal_id FROM wallets WHERE id = NEW.wallet_id) != NEW.journal_id
              THEN RAISE(ABORT, 'TX_WALLET_JOURNAL_MISMATCH: Dompet tidak dimiliki oleh jurnal transaksi.')
            END;
          END;
        ''');

        final testState = RinariState(repositories: repos, databaseExecutor: NativeDatabase.memory());
        await testState.initialize();

        // 4. Perform Split Reconciliation:
        // Personal = 6,000,000, Bisnis = 4,000,000 (Total = 10,000,000)
        await testState.reconcileWallet(
          walletId: 'w_split',
          initialBalanceByJournal: {
            'journal_default': 6000000,
            'j_bisnis': 4000000,
          },
        );

        // 5. Verify database state
        // Base wallet in journal_default has 6,000,000 initial balance and status RESOLVED
        final baseWalletRow = await db.customSelect(
          "SELECT initial_balance, reconciliation_status FROM wallets WHERE id = 'w_split';",
        ).getSingle();
        expect(baseWalletRow.read<int>('initial_balance'), equals(6000000));
        expect(baseWalletRow.read<String>('reconciliation_status'), equals('RESOLVED'));

        // Companion wallet in j_bisnis was created with 4,000,000 initial balance and status RESOLVED
        final companionRow = await db.customSelect(
          "SELECT id, initial_balance, reconciliation_status FROM wallets WHERE journal_id = 'j_bisnis';",
        ).getSingle();
        expect(companionRow.read<int>('initial_balance'), equals(4000000));
        expect(companionRow.read<String>('reconciliation_status'), equals('RESOLVED'));
        final companionWalletId = companionRow.read<String>('id');

        // Business transaction was cleanly repointed to the companion wallet!
        final bizTxRow = await db.customSelect(
          "SELECT wallet_id FROM transactions WHERE id = 'tx_biz_split';",
        ).getSingle();
        expect(bizTxRow.read<String>('wallet_id'), equals(companionWalletId));

        // Personal transaction remained pointed to base wallet
        final persTxRow = await db.customSelect(
          "SELECT wallet_id FROM transactions WHERE id = 'tx_pers_split';",
        ).getSingle();
        expect(persTxRow.read<String>('wallet_id'), equals('w_split'));

        // Verify foreign key integrity
        final fkCheck = await db.customSelect('PRAGMA foreign_key_check;').get();
        expect(fkCheck.isEmpty, isTrue);

        testState.dispose();
      });

      test('Balance Conservation: Strict wealth conservation with mixed income and expense across multiple journals', () async {
        // 1. Setup secondary journal
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_side_hustle', 'Side Hustle', 0, 0, $baseEpoch, $baseEpoch);
        ''');

        // Categories
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, is_default, created_at, updated_at)
          VALUES ('cat_inc_p', 'journal_default', 'Gaji', 'INCOME', 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, is_default, created_at, updated_at)
          VALUES ('cat_exp_p', 'journal_default', 'Makan', 'EXPENSE', 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, is_default, created_at, updated_at)
          VALUES ('cat_inc_s', 'j_side_hustle', 'Proyek', 'INCOME', 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, is_default, created_at, updated_at)
          VALUES ('cat_exp_s', 'j_side_hustle', 'Server', 'EXPENSE', 0, $baseEpoch, $baseEpoch);
        ''');

        // Ambiguous wallet: Initial 10,000,000
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_conserved', 'journal_default', 'Rekening BCA Campuran', 'BANK', 'IDR', 10000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        // Transactions in journal_default: +2M income, -1M expense (Net: +1M)
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_cp_1', 'w_conserved', 'journal_default', 'cat_inc_p', 'INCOME', 2000000, 2000000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Gaji', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_cp_2', 'w_conserved', 'journal_default', 'cat_exp_p', 'EXPENSE', 1000000, 1000000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Makan', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');

        // Transactions in j_side_hustle: +3M income, -5M expense (Net: -2M)
        await db.customStatement('DROP TRIGGER trg_validate_tx_wallet_journal_insert;');
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_cs_1', 'w_conserved', 'j_side_hustle', 'cat_inc_s', 'INCOME', 3000000, 3000000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Proyek', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_cs_2', 'w_conserved', 'j_side_hustle', 'cat_exp_s', 'EXPENSE', 5000000, 5000000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Server', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');
        await db.customStatement('''
          CREATE TRIGGER trg_validate_tx_wallet_journal_insert
          BEFORE INSERT ON transactions
          FOR EACH ROW
          WHEN NEW.wallet_id IS NOT NULL AND NEW.is_deleted = 0
          BEGIN
            SELECT CASE
              WHEN (SELECT journal_id FROM wallets WHERE id = NEW.wallet_id) != NEW.journal_id
              THEN RAISE(ABORT, 'TX_WALLET_JOURNAL_MISMATCH: Dompet tidak dimiliki oleh jurnal transaksi.')
            END;
          END;
        ''');

        // Theoretical true wealth across both journals = 10M + 1M - 2M = 9M
        const expectedTotalTrueWealth = 9000000;

        // Perform split reconciliation: J1 = 7M, Side Hustle = 3M (Total = 10M)
        await repos.wallets.reconcileWallet(
          walletId: 'w_conserved',
          initialBalanceByJournal: {
            'journal_default': 7000000,
            'j_side_hustle': 3000000,
          },
        );

        // Verify balance in journal_default: 7M + 1M = 8M
        final balDefault = await repos.wallets.getWalletById('w_conserved');
        expect(balDefault?.balance, equals(8000000.0));

        // Verify balance in j_side_hustle: 3M - 2M = 1M
        final companionId = 'w_conserved_j_side_hustle';
        final balSideHustle = await repos.wallets.getWalletById(companionId);
        expect(balSideHustle?.balance, equals(1000000.0));

        // Combined Wealth Conservation Check: 8M + 1M = 9M
        final combinedTotal = (balDefault?.balance ?? 0) + (balSideHustle?.balance ?? 0);
        expect(combinedTotal, equals(expectedTotalTrueWealth.toDouble()));
      });

      test('Reconciliation rejects invalid sum allocation (sum != historical initial balance)', () async {
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_invalid_alloc', 'journal_default', 'Dompet Cacat', 'CASH', 'IDR', 5000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        // Attempting to allocate 4,000,000 when 5,000,000 is required
        expect(
          () => repos.wallets.reconcileWallet(
            walletId: 'w_invalid_alloc',
            initialBalanceByJournal: {'journal_default': 4000000},
          ),
          throwsA(predicate((e) => e.toString().contains('RECONCILIATION_BALANCE_MISMATCH'))),
        );

        // Attempting to allocate 6,000,000 when 5,000,000 is required
        expect(
          () => repos.wallets.reconcileWallet(
            walletId: 'w_invalid_alloc',
            initialBalanceByJournal: {'journal_default': 6000000},
          ),
          throwsA(predicate((e) => e.toString().contains('RECONCILIATION_BALANCE_MISMATCH'))),
        );
      });

      test('WARNING-1 Hardening: Rejects negative allocation amounts even if total matches', () async {
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_neg_test', 'journal_default', 'Dompet Negatif', 'CASH', 'IDR', 5000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        // Allocating -1,000,000 and 6,000,000 (sum = 5,000,000) -> MUST FAIL with INVALID_ALLOCATION_AMOUNT
        expect(
          () => repos.wallets.reconcileWallet(
            walletId: 'w_neg_test',
            initialBalanceByJournal: {
              'journal_default': -1000000,
              'j_bisnis': 6000000,
            },
          ),
          throwsA(predicate((e) => e.toString().contains('INVALID_ALLOCATION_AMOUNT'))),
        );
      });

      test('WARNING-2 Hardening: Automatically covers unallocated/archived journals with historical transactions', () async {
        // Create an archived journal that has a historical transaction
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, archived_at, created_at, updated_at)
          VALUES ('j_archived_audit', 'Proyek Lama Arsip', 0, 1, $baseEpoch, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, is_default, created_at, updated_at)
          VALUES ('cat_arch', 'j_archived_audit', 'Audit Biaya', 'EXPENSE', 0, $baseEpoch, $baseEpoch);
        ''');

        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_arch_tx_test', 'journal_default', 'Dompet Arsip Tx', 'BANK', 'IDR', 8000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        // Historical transaction in archived journal
        await db.customStatement('DROP TRIGGER trg_validate_tx_wallet_journal_insert;');
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_arch_1', 'w_arch_tx_test', 'j_archived_audit', 'cat_arch', 'EXPENSE', 2500000, 2500000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Biaya Server Lama', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');
        await db.customStatement('''
          CREATE TRIGGER trg_validate_tx_wallet_journal_insert
          BEFORE INSERT ON transactions
          FOR EACH ROW
          WHEN NEW.wallet_id IS NOT NULL AND NEW.is_deleted = 0
          BEGIN
            SELECT CASE
              WHEN (SELECT journal_id FROM wallets WHERE id = NEW.wallet_id) != NEW.journal_id
              THEN RAISE(ABORT, 'TX_WALLET_JOURNAL_MISMATCH: Dompet tidak dimiliki oleh jurnal transaksi.')
            END;
          END;
        ''');

        // Caller only provides allocation for journal_default (8,000,000)
        // j_archived_audit is NOT mentioned in the caller map!
        await repos.wallets.reconcileWallet(
          walletId: 'w_arch_tx_test',
          initialBalanceByJournal: {'journal_default': 8000000},
        );

        // Verification:
        // 1. Companion wallet in j_archived_audit was created automatically with initialBalance = 0
        final companionRow = await db.customSelect(
          "SELECT id, initial_balance, reconciliation_status FROM wallets WHERE journal_id = 'j_archived_audit';",
        ).getSingle();
        expect(companionRow.read<int>('initial_balance'), equals(0));
        expect(companionRow.read<String>('reconciliation_status'), equals('RESOLVED'));

        final companionId = companionRow.read<String>('id');
        expect(companionId, equals('w_arch_tx_test_j_archived_audit'));

        // 2. Transaction in j_archived_audit was successfully re-pointed to companion wallet!
        final txRow = await db.customSelect(
          "SELECT wallet_id FROM transactions WHERE id = 'tx_arch_1';",
        ).getSingle();
        expect(txRow.read<String>('wallet_id'), equals(companionId));

        // 3. Zero unhandled cross-journal transactions
        final unhandledCount = await db.customSelect(
          "SELECT COUNT(*) as c FROM transactions WHERE wallet_id = 'w_arch_tx_test' AND journal_id != 'journal_default';",
        ).getSingle();
        expect(unhandledCount.read<int>('c'), equals(0));
      });

      test('WARNING-3 Hardening: Rejects subsequent reconciliation attempt on an already RESOLVED wallet', () async {
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, reconciliation_status, created_at, updated_at)
          VALUES ('w_double_test', 'journal_default', 'Dompet Double', 'CASH', 'IDR', 3000000, 0, 'PENDING_USER_RESOLUTION', $baseEpoch, $baseEpoch);
        ''');

        // First call: succeeds
        await repos.wallets.reconcileWallet(
          walletId: 'w_double_test',
          initialBalanceByJournal: {'journal_default': 3000000},
        );

        // Second call: MUST FAIL with StateError WALLET_ALREADY_RESOLVED
        expect(
          () => repos.wallets.reconcileWallet(
            walletId: 'w_double_test',
            initialBalanceByJournal: {'journal_default': 3000000},
          ),
          throwsA(isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('WALLET_ALREADY_RESOLVED'),
          )),
        );
      });
    });

    // ========================================================================
    // 4. UI Widget Tests: WalletsScreen & JournalManagementScreen
    // ========================================================================
    group('4. UI Widget Verification', () {
      testWidgets('WalletsScreen renders Active Journal Indicator and Empty State when empty', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: WalletsScreen(state: state),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Check Active Journal Indicator
        expect(find.textContaining('Jurnal Aktif:'), findsOneWidget);
        expect(find.text('Personal'), findsWidgets);

        // 2. Check Empty State
        expect(find.text('Belum Ada Sumber Dana'), findsOneWidget);
        expect(find.text('Tambah Dompet Baru'), findsOneWidget);
        expect(find.text('Daftar Dompet & Rekening'), findsOneWidget);
      });

      testWidgets('WalletsScreen displays reconciliation warning banner when pending wallets exist', (tester) async {
        // Add pending wallet
        final pendingWallet = Wallet(
          id: 'w_ui_pending',
          journalId: state.activeJournalId,
          name: 'BCA Rekonsiliasi',
          type: WalletType.bank,
          currency: 'IDR',
          balance: 2000000.0,
          reconciliationStatus: 'PENDING_USER_RESOLUTION',
        );
        await state.addWallet(pendingWallet);

        await tester.pumpWidget(
          MaterialApp(
            home: WalletsScreen(state: state),
          ),
        );
        await tester.pumpAndSettle();

        // Warning banner must be visible
        expect(find.text('Rekonsiliasi Kepemilikan Dompet'), findsOneWidget);
        expect(find.textContaining('Rekonsiliasi BCA Rekonsiliasi'), findsOneWidget);
        expect(find.text('Perlu Rekonsiliasi'), findsOneWidget);
      });

      testWidgets('JournalManagementScreen shows PopupMenu for default journal and renders archived section', (tester) async {
        // Add an archived journal
        const archivedJ = JournalContext(
          id: 'j_ui_archived',
          name: 'Proyek Selesai',
          description: 'Proyek lama yang sudah tuntas',
          icon: Icons.inventory_2_outlined,
          isArchived: true,
        );
        await state.addJournal(archivedJ);

        await tester.pumpWidget(
          MaterialApp(
            home: JournalManagementScreen(state: state),
          ),
        );
        await tester.pumpAndSettle();

        // Check active journal list
        expect(find.text('Personal'), findsOneWidget);
        expect(find.text('Pemisahan Konteks Keuangan'), findsOneWidget);

        // Check PopupMenuButton is present (even for default journal)
        expect(find.byIcon(Icons.more_vert), findsWidgets);

        // Check archived section
        expect(find.textContaining('Jurnal Diarsipkan'), findsOneWidget);
        expect(find.text('Proyek Selesai'), findsOneWidget);
        expect(find.text('DIARSIPKAN'), findsOneWidget);
        expect(find.text('Aktifkan'), findsOneWidget);
      });
    });

    group('5. H-B-02: Soft-Deleted Transactions Stay Excluded After Wallet Reconciliation', () {
      test('reconcileWallet keeps soft-deleted rows excluded across state metrics, CSV, and disk reopen', () async {
        final tempDir = Directory.systemTemp.createTempSync('rinari_hb02_recon_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final dbFile = File('${tempDir.path}/recon_soft_delete.sqlite');

        // 1. Seed disk database with an ambiguous wallet, 1 active tx, and 1 soft-deleted tx
        final diskDb1 = RinariDatabase(NativeDatabase(dbFile));
        var db1Closed = false;
        addTearDown(() async {
          if (!db1Closed) await diskDb1.close();
        });
        final diskState1 = RinariState(repositories: RinariRepositories.fromDatabase(diskDb1));
        await diskState1.initialize();

        await diskState1.createJournal(
          const JournalContext(
            id: 'j_side_hb02',
            name: 'Side Hustle',
            description: 'Sampingan',
            icon: Icons.work_outline,
          ),
          activate: false,
        );
        await diskState1.addWallet(
          const Wallet(
            id: 'w_hb02_pending',
            journalId: 'journal_default',
            name: 'Dompet Gabungan',
            type: WalletType.bank,
            balance: 1000000,
            currency: 'IDR',
            reconciliationStatus: 'PENDING_USER_RESOLUTION',
          ),
        );

        final now = DateTime.now().toUtc();
        await diskState1.addTransaction(
          TransactionItem(
            id: 'tx_hb02_active_exp',
            description: 'Kopi Aktif',
            amount: 50000,
            type: TransactionType.expense,
            categoryId: 'food',
            walletId: 'w_hb02_pending',
            journalId: 'journal_default',
            timestamp: now,
          ),
        );
        await diskState1.addTransaction(
          TransactionItem(
            id: 'tx_hb02_deleted_inc',
            description: 'Bonus Terhapus',
            amount: 300000,
            type: TransactionType.income,
            categoryId: 'salary',
            walletId: 'w_hb02_pending',
            journalId: 'journal_default',
            timestamp: now.add(const Duration(seconds: 1)),
          ),
        );
        await diskState1.addTransaction(
          TransactionItem(
            id: 'tx_hb02_deleted_exp',
            description: 'Belanja Terhapus',
            amount: 120000,
            type: TransactionType.expense,
            categoryId: 'shopping',
            walletId: 'w_hb02_pending',
            journalId: 'journal_default',
            timestamp: now.add(const Duration(seconds: 2)),
          ),
        );

        // Soft-delete two transactions before reconciliation
        await diskState1.deleteTransaction('tx_hb02_deleted_inc');
        await diskState1.deleteTransaction('tx_hb02_deleted_exp');

        expect(diskState1.transactions.map((t) => t.id).toList(), ['tx_hb02_active_exp']);
        expect(diskState1.monthlyIncome, 0.0);
        expect(diskState1.monthlyExpense, 50000.0);
        expect(
          await diskState1.repositories!.transactions.calculateWalletBalance('w_hb02_pending'),
          950000,
        );

        // 2. Execute split reconciliation via RinariState
        await diskState1.reconcileWallet(
          walletId: 'w_hb02_pending',
          initialBalanceByJournal: {
            'journal_default': 700000,
            'j_side_hb02': 300000,
          },
        );

        // Soft-deleted rows MUST NOT reappear in active state, metrics, or CSV
        expect(diskState1.transactions.map((t) => t.id).toList(), ['tx_hb02_active_exp']);
        expect(diskState1.allTransactionsGlobal.map((t) => t.id).toList(), ['tx_hb02_active_exp']);
        expect(diskState1.monthlyIncome, 0.0);
        expect(diskState1.monthlyExpense, 50000.0);
        expect(diskState1.recentTransactions.map((t) => t.id).toList(), ['tx_hb02_active_exp']);
        expect(diskState1.categoryExpenses, {'food': 50000.0});
        final csvAfterRecon = diskState1.exportTransactionsAsCsv(activeJournalOnly: false);
        expect(csvAfterRecon, contains('tx_hb02_active_exp'));
        expect(csvAfterRecon, isNot(contains('tx_hb02_deleted_inc')));
        expect(csvAfterRecon, isNot(contains('tx_hb02_deleted_exp')));

        // State balances must match SQLite balances exactly
        final sqlBalMain = await diskState1.repositories!.transactions.calculateWalletBalance('w_hb02_pending');
        final sqlBalSide = await diskState1.repositories!.transactions.calculateWalletBalance('w_hb02_pending_j_side_hb02');
        expect(sqlBalMain, 650000); // 700,000 - 50,000
        expect(sqlBalSide, 300000);
        expect(diskState1.totalBalance, 650000.0);
        expect(
          diskState1.allWalletsGlobal.firstWhere((w) => w.id == 'w_hb02_pending_j_side_hb02').balance,
          300000.0,
        );

        // 3. Close DB and reopen from disk -> verify identical consistency
        diskState1.dispose();
        await diskDb1.close();
        db1Closed = true;

        final diskDb2 = RinariDatabase(NativeDatabase(dbFile));
        addTearDown(() async => await diskDb2.close());
        final diskState2 = RinariState(repositories: RinariRepositories.fromDatabase(diskDb2));
        await diskState2.initialize();
        addTearDown(diskState2.dispose);

        expect(diskState2.transactions.map((t) => t.id).toList(), ['tx_hb02_active_exp']);
        expect(diskState2.monthlyIncome, 0.0);
        expect(diskState2.monthlyExpense, 50000.0);
        expect(diskState2.recentTransactions.map((t) => t.id).toList(), ['tx_hb02_active_exp']);
        expect(diskState2.categoryExpenses, {'food': 50000.0});
        expect(diskState2.totalBalance, 650000.0);
        expect(
          diskState2.allWalletsGlobal.firstWhere((w) => w.id == 'w_hb02_pending_j_side_hb02').balance,
          300000.0,
        );
      });
    });
  });
}
