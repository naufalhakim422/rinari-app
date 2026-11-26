import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  const baseEpoch = 1715000000000; // May 2024 (valid range)

  group('RINARI Step 3.4 Stage 2: Initial Hydration & Zero-State Tests', () {
    test('1. Permutation 1 (0 Wallet, 1 Default Journal, 0 Tx): Hydrates to empty state gracefully without dummy data', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);

      // Prior to initialization: legacy mock data exists for backward compatibility
      expect(state.status, StateStatus.initial);
      expect(state.wallets.isNotEmpty, isTrue);

      await state.initialize();

      // After initialization: SQLite V3 becomes single source of truth
      expect(state.status, StateStatus.ready);
      expect(state.isReady, isTrue);

      // 0 wallets, 1 default initial journal ('Personal'), 0 transactions
      expect(state.wallets, isEmpty);
      expect(state.activeWallets, isEmpty);
      expect(state.journals.length, equals(1));
      expect(state.activeJournalId, equals('journal_default'));
      expect(state.hasActiveJournal, isTrue);
      expect(state.transactions, isEmpty);
      expect(state.categories.length, equals(14)); // 14 default categories

      // Wallet IDs null in zero state
      expect(state.defaultWalletIdOrNull, isNull);
      expect(state.hasDefaultWallet, isFalse);

      // Financial calculations return 0.0 without throwing
      expect(state.totalBalance, equals(0.0));
      expect(state.monthlyIncome, equals(0.0));
      expect(state.monthlyExpense, equals(0.0));
      expect(state.recentTransactions, isEmpty);
      expect(state.filteredTransactions, isEmpty);
      expect(state.categoryExpenses, isEmpty);

      // Helper methods resolve safely
      expect(state.getWalletName(null), equals('Tanpa Dompet'));
      expect(state.getWalletName('w_missing'), equals('Dompet Tidak Dikenal'));
      expect(state.getJournalName(null), equals('Tanpa Jurnal'));
      expect(state.getJournalName('j_missing'), equals('Jurnal Tidak Dikenal'));

      // CSV export does not crash on empty collections
      expect(state.exportTransactionsAsCsv(), contains('ID,Tanggal,Waktu'));

      await db.close();
    });

    test('2. Permutation 2 (0 Wallet, Ada Journal, 0 Tx): Resolves active journal and empty wallet', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customStatement('UPDATE journal_contexts SET is_default = 0;');
      // Seed 1 journal in SQLite
      await db.customStatement('''
        INSERT INTO journal_contexts (id, name, description, icon_code, color_value, is_default, created_at, updated_at)
        VALUES ('j_personal', 'Pribadi', '', 'book', 4282548848, 1, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);

      await state.initialize();

      expect(state.status, StateStatus.ready);
      expect(state.wallets, isEmpty);
      expect(state.defaultWalletIdOrNull, isNull);
      expect(state.hasDefaultWallet, isFalse);

      expect(state.journals.length, equals(2));
      expect(state.activeJournalIdOrNull, equals('j_personal'));
      expect(state.activeJournalId, equals('j_personal'));
      expect(state.hasActiveJournal, isTrue);
      expect(state.activeJournal?.name, equals('Pribadi'));

      await db.close();
    });

    test('3. Permutation 3 (Ada Wallet, 0 Journal, 0 Tx): Resolves default wallet and empty journal', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      // Archive the default journal so getAllJournals() resolves to empty without violating foreign keys
      await db.customStatement('UPDATE journal_contexts SET is_default = 0, is_archived = 1, archived_at = created_at, updated_at = created_at WHERE id = \'journal_default\';');
      // Seed 1 wallet with 750,000 balance attached to journal_default
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, icon_code, color_value, is_archived, created_at, updated_at)
        VALUES ('w_bca', 'journal_default', 'BCA Utama', 'BANK', 'IDR', 750000, 'account_balance', 4282548848, 0, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);

      await state.initialize();

      expect(state.status, StateStatus.ready);
      expect(state.journals, isEmpty);
      expect(state.activeJournalIdOrNull, isNull);
      expect(state.hasActiveJournal, isFalse);

      expect(state.allWalletsGlobal.length, equals(1));
      expect(state.defaultWalletIdOrNull, equals('w_bca'));
      expect(state.defaultWalletId, equals('w_bca'));
      expect(state.hasDefaultWallet, isTrue);
      expect(state.defaultWallet?.name, equals('BCA Utama'));
      expect(state.totalBalance, equals(750000.0));

      await db.close();
    });

    test('4. Permutation 4 (Ada Wallet, Ada Journal, 0 Tx): Resolves both entities with zero transactions', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customStatement('UPDATE journal_contexts SET is_default = 0;');
      await db.customStatement('''
        INSERT INTO journal_contexts (id, name, is_default, created_at, updated_at)
        VALUES ('j_work', 'Pekerjaan', 1, $baseEpoch, $baseEpoch);
      ''');
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
        VALUES ('w_cash', 'j_work', 'Dompet Tunai', 'CASH', 'IDR', 250000, 0, $baseEpoch, $baseEpoch);
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);

      await state.initialize();

      expect(state.status, StateStatus.ready);
      expect(state.hasActiveJournal, isTrue);
      expect(state.hasDefaultWallet, isTrue);
      expect(state.activeJournalId, equals('j_work'));
      expect(state.defaultWalletId, equals('w_cash'));
      expect(state.transactions, isEmpty);
      expect(state.totalBalance, equals(250000.0));

      await db.close();
    });

    test('5. Permutation 5 (Ada Wallet, Ada Journal, Ada Tx): Hydrates all collections and ledger math accurately', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      await db.customStatement('UPDATE journal_contexts SET is_default = 0;');
      await db.customStatement('''
        INSERT INTO journal_contexts (id, name, is_default, created_at, updated_at)
        VALUES ('j_biz', 'Bisnis', 1, $baseEpoch, $baseEpoch);
      ''');
      await db.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
        VALUES ('w_mandiri', 'j_biz', 'Mandiri Bisnis', 'BANK', 'IDR', 1000000, 0, $baseEpoch, $baseEpoch);
      ''');
      await db.customStatement("UPDATE categories SET journal_id = 'j_biz';");

      final now = DateTime.now();
      final nowEpoch = now.millisecondsSinceEpoch;
      // Insert 1 Expense (200,000) and 1 Income (500,000)
      await db.customStatement('''
        INSERT INTO transactions (
          id, wallet_id, journal_id, category_id, type, amount, converted_amount,
          original_currency_code, converted_currency_code, exchange_rate_scaled,
          timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
          is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
        ) VALUES (
          'tx_exp_1', 'w_mandiri', 'j_biz', 'food', 'EXPENSE', 200000, 200000,
          'IDR', 'IDR', 100000000, $nowEpoch, 'Asia/Jakarta', 420, 'Beli Makan', 'PENDING',
          0, 0, 0, 0, 0, $nowEpoch, $nowEpoch
        );
      ''');
      await db.customStatement('''
        INSERT INTO transactions (
          id, wallet_id, journal_id, category_id, type, amount, converted_amount,
          original_currency_code, converted_currency_code, exchange_rate_scaled,
          timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
          is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
        ) VALUES (
          'tx_inc_1', 'w_mandiri', 'j_biz', 'salary', 'INCOME', 500000, 500000,
          'IDR', 'IDR', 100000000, $nowEpoch, 'Asia/Jakarta', 420, 'Klien Bayar', 'PENDING',
          0, 0, 0, 0, 0, $nowEpoch, $nowEpoch
        );
      ''');

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);

      await state.initialize();

      expect(state.status, StateStatus.ready);
      expect(state.transactions.length, equals(2));
      // Wallet balance: initial 1,000,000 + 500,000 - 200,000 = 1,300,000
      expect(state.totalBalance, equals(1300000.0));
      expect(state.monthlyIncome, equals(500000.0));
      expect(state.monthlyExpense, equals(200000.0));

      await db.close();
    });

    test('6. Atomic Cache Publication: Cache does not expose partial data during loading', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);

      var observedWhileLoadingWalletsNotEmpty = false;
      state.addListener(() {
        if (state.isLoading) {
          // While loading, state should not prematurely expose empty or partial ready state
          if (state.wallets.isNotEmpty) {
            observedWhileLoadingWalletsNotEmpty = true;
          }
        }
      });

      await state.initialize();

      expect(observedWhileLoadingWalletsNotEmpty, isTrue); // Maintained old cache until ready
      expect(state.isReady, isTrue);
      expect(state.wallets, isEmpty); // Swapped atomically to empty on ready

      await db.close();
    });
  });
}
