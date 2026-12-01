import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  const baseEpoch = 1715000000000; // May 2024

  group('RINARI Step 3.5.6.3: Dynamic Multi-Journal & Isolation Test Suite', () {
    // ========================================================================
    // PART 1: Database Triggers 31-39 Enforcement (Strict Cross-Journal Isolation)
    // ========================================================================
    group('1. Database Triggers (Triggers 31-39) Cross-Journal Isolation', () {
      late RinariDatabase db;

      setUp(() async {
        db = RinariDatabase(NativeDatabase.memory());
        // Verify triggers installed
        final countRow = await db.customSelect("SELECT COUNT(*) as c FROM sqlite_master WHERE type = 'trigger';").getSingle();
        expect(countRow.read<int>('c'), equals(39));
      });

      tearDown(() async {
        await db.close();
      });

      test('Trigger 31: Rejects wallet insert with non-existent journal_id', () async {
        expect(
          () => db.customStatement('''
            INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
            VALUES ('w_invalid', 'j_ghost', 'Ghost Wallet', 'CASH', 'IDR', 10000, 0, $baseEpoch, $baseEpoch);
          '''),
          throwsA(predicate((e) => e.toString().contains('WALLET_JOURNAL_NOT_FOUND'))),
        );
      });

      test('Trigger 32: Rejects wallet journal_id update when transactions exist', () async {
        // 1. Create 2 journals
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_a', 'Journal A', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_b', 'Journal B', 0, 0, $baseEpoch, $baseEpoch);
        ''');

        // 2. Create wallet in journal A
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
          VALUES ('w_a', 'j_a', 'Wallet A', 'CASH', 'IDR', 100000, 0, $baseEpoch, $baseEpoch);
        ''');

        // 3. Create category in journal A
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
          VALUES ('cat_a', 'j_a', 'Category A', 'EXPENSE', 'category', 4282548848, 0, $baseEpoch, $baseEpoch);
        ''');

        // 4. Create transaction in journal A
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_a', 'w_a', 'j_a', 'cat_a', 'EXPENSE', 10000, 10000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Tx A', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');

        // 5. Attempt to reassign wallet A to journal B -> MUST FAIL
        expect(
          () => db.customStatement('''
            UPDATE wallets SET journal_id = 'j_b' WHERE id = 'w_a';
          '''),
          throwsA(predicate((e) => e.toString().contains('WALLET_JOURNAL_LOCKED'))),
        );
      });

      test('Trigger 33: Rejects transaction insert if wallet belongs to different journal', () async {
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_1', 'Journal 1', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_2', 'Journal 2', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
          VALUES ('w_j1', 'j_1', 'Wallet J1', 'CASH', 'IDR', 50000, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
          VALUES ('cat_j2', 'j_2', 'Category J2', 'EXPENSE', 'category', 4282548848, 0, $baseEpoch, $baseEpoch);
        ''');

        // Transaction in j_2 referencing w_j1 (from j_1)
        expect(
          () => db.customStatement('''
            INSERT INTO transactions (
              id, wallet_id, journal_id, category_id, type, amount, converted_amount,
              original_currency_code, converted_currency_code, exchange_rate_scaled,
              timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
              is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
            ) VALUES (
              'tx_mismatch_w', 'w_j1', 'j_2', 'cat_j2', 'EXPENSE', 10000, 10000,
              'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Mismatch', 'PENDING',
              0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
            );
          '''),
          throwsA(predicate((e) => e.toString().contains('TX_WALLET_JOURNAL_MISMATCH'))),
        );
      });

      test('Trigger 34: Rejects category insert with non-existent journal_id', () async {
        expect(
          () => db.customStatement('''
            INSERT INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
            VALUES ('cat_ghost', 'j_ghost', 'Ghost Category', 'EXPENSE', 'category', 4282548848, 0, $baseEpoch, $baseEpoch);
          '''),
          throwsA(predicate((e) => e.toString().contains('CATEGORY_JOURNAL_NOT_FOUND'))),
        );
      });

      test('Trigger 35: Rejects category journal_id update when transactions exist', () async {
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_alpha', 'Alpha', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_beta', 'Beta', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
          VALUES ('w_alpha', 'j_alpha', 'Wallet Alpha', 'CASH', 'IDR', 50000, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
          VALUES ('cat_alpha', 'j_alpha', 'Cat Alpha', 'EXPENSE', 'category', 4282548848, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO transactions (
            id, wallet_id, journal_id, category_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_alpha', 'w_alpha', 'j_alpha', 'cat_alpha', 'EXPENSE', 5000, 5000,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Alpha Tx', 'PENDING',
            0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');

        // Update category journal_id -> MUST FAIL
        expect(
          () => db.customStatement('''
            UPDATE categories SET journal_id = 'j_beta' WHERE id = 'cat_alpha';
          '''),
          throwsA(predicate((e) => e.toString().contains('CATEGORY_JOURNAL_LOCKED'))),
        );
      });

      test('Trigger 36: Rejects transaction insert if category belongs to different journal', () async {
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_x', 'Journal X', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_y', 'Journal Y', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
          VALUES ('w_x', 'j_x', 'Wallet X', 'CASH', 'IDR', 50000, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
          VALUES ('cat_y', 'j_y', 'Category Y', 'EXPENSE', 'category', 4282548848, 0, $baseEpoch, $baseEpoch);
        ''');

        // Transaction in j_x referencing category cat_y (from j_y)
        expect(
          () => db.customStatement('''
            INSERT INTO transactions (
              id, wallet_id, journal_id, category_id, type, amount, converted_amount,
              original_currency_code, converted_currency_code, exchange_rate_scaled,
              timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
              is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
            ) VALUES (
              'tx_mismatch_c', 'w_x', 'j_x', 'cat_y', 'EXPENSE', 10000, 10000,
              'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Mismatch', 'PENDING',
              0, 0, 0, 0, 0, $baseEpoch, $baseEpoch
            );
          '''),
          throwsA(predicate((e) => e.toString().contains('TX_CATEGORY_JOURNAL_MISMATCH'))),
        );
      });

      test('Triggers 37-39: Rejects destructive journal deletion when entities exist', () async {
        // Test Trigger 37: Blocked due to existing wallet
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_del_w', 'Journal With Wallet', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at)
          VALUES ('w_del', 'j_del_w', 'Wallet Del', 'CASH', 'IDR', 50000, 0, $baseEpoch, $baseEpoch);
        ''');
        expect(
          () => db.customStatement("DELETE FROM journal_contexts WHERE id = 'j_del_w';"),
          throwsA(predicate((e) => e.toString().contains('JOURNAL_DELETE_RESTRICT_WALLETS'))),
        );

        // Test Trigger 38: Blocked due to existing category
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_del_c', 'Journal With Category', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO categories (id, journal_id, name, type, icon_code, color_value, is_default, created_at, updated_at)
          VALUES ('cat_del', 'j_del_c', 'Cat Del', 'EXPENSE', 'category', 4282548848, 0, $baseEpoch, $baseEpoch);
        ''');
        expect(
          () => db.customStatement("DELETE FROM journal_contexts WHERE id = 'j_del_c';"),
          throwsA(predicate((e) => e.toString().contains('JOURNAL_DELETE_RESTRICT_CATEGORIES'))),
        );

        // Test Trigger 39: Blocked due to existing transaction
        await db.customStatement('''
          INSERT INTO journal_contexts (id, name, is_default, is_archived, created_at, updated_at)
          VALUES ('j_del_t', 'Journal With Tx', 0, 0, $baseEpoch, $baseEpoch);
        ''');
        await db.customStatement('''
          INSERT INTO transactions (
            id, journal_id, type, amount, converted_amount,
            original_currency_code, converted_currency_code, exchange_rate_scaled,
            timestamp, timezone_name, timezone_offset_minutes, description, sync_status,
            is_note, is_system_adjustment, is_reversal, is_reversed, is_deleted, created_at, updated_at
          ) VALUES (
            'tx_del', 'j_del_t', 'NOTE', 0, 0,
            'IDR', 'IDR', 100000000, $baseEpoch, 'Asia/Jakarta', 420, 'Tx Note', 'PENDING',
            1, 0, 0, 0, 0, $baseEpoch, $baseEpoch
          );
        ''');
        expect(
          () => db.customStatement("DELETE FROM journal_contexts WHERE id = 'j_del_t';"),
          throwsA(predicate((e) => e.toString().contains('JOURNAL_DELETE_RESTRICT_TRANSACTIONS'))),
        );
      });
    });

    // ========================================================================
    // PART 2: V2 -> V3 Migration Engine Verification
    // ========================================================================
    group('2. V2 -> V3 Migration Engine Verification', () {
      test('Initializes Drift to V3, reconciles default journal and installs 39 triggers', () async {
        final db = RinariDatabase(NativeDatabase.memory());
        final repos = RinariRepositories.fromDatabase(db);
        await repos.validateSchema();

        // Verify foreign key integrity
        final fkErrors = await db.customSelect('PRAGMA foreign_key_check;').get();
        expect(fkErrors, isEmpty);

        // Verify version is 3
        final versionRow = await db.customSelect('PRAGMA user_version;').getSingle();
        expect(versionRow.read<int>('user_version'), equals(3));

        // Verify default journal exists
        final defaultJournal = await repos.journals.getDefaultJournal();
        expect(defaultJournal, isNotNull);
        expect(defaultJournal!.id, equals('journal_default'));
        expect(defaultJournal.name, equals('Personal'));

        // Verify categories seeded for default journal
        final defaultCategories = await repos.categories.getCategoriesByJournal('journal_default');
        expect(defaultCategories.length, equals(14));

        await db.close();
      });
    });

    // ========================================================================
    // PART 3: Dynamic Multi-Journal & State Scoping
    // ========================================================================
    group('3. Dynamic Multi-Journal State Scoping & Isolation', () {
      late RinariDatabase db;
      late RinariRepositories repos;
      late RinariState state;

      setUp(() async {
        db = RinariDatabase(NativeDatabase.memory());
        repos = RinariRepositories.fromDatabase(db);
        state = RinariState(repositories: repos);
        await state.initialize();
      });

      tearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      test('New journal starts with zero wallets, zero user categories, zero transactions, zero balance', () async {
        // 1. Create a new journal dynamically
        const newJournal = JournalContext(
          id: 'j_freelance',
          name: 'Freelance & Sampingan',
          description: 'Pekerjaan lepas',
          icon: Icons.work_outline,
        );

        await state.createJournal(newJournal);

        // 2. Verify zero-state invariants
        expect(state.activeJournalId, equals('j_freelance'));
        expect(state.activeJournal?.name, equals('Freelance & Sampingan'));
        expect(state.wallets, isEmpty);
        expect(state.activeWallets, isEmpty);
        expect(state.transactions, isEmpty);
        expect(state.totalBalance, equals(0.0));
        expect(state.monthlyIncome, equals(0.0));
        expect(state.monthlyExpense, equals(0.0));
        expect(state.defaultWalletIdOrNull, isNull);
        expect(state.hasDefaultWallet, isFalse);
      });

      test('Financial data isolation: Wallets, balances, transactions, and CSV exports remain strictly isolated', () async {
        // 1. Create Journal "Bisnis"
        const bizJournal = JournalContext(
          id: 'j_bisnis',
          name: 'Bisnis Retail',
          description: 'Toko retail',
          icon: Icons.store_outlined,
        );
        await state.createJournal(bizJournal);

        // 2. In default journal ('journal_default'): Add 1 wallet and 1 income tx
        state.setActiveJournal('journal_default');
        const personalWallet = Wallet(
          id: 'w_pers_cash',
          journalId: 'journal_default',
          name: 'Dompet Pribadi Tunai',
          type: WalletType.cash,
          balance: 300000,
          currency: 'IDR',
        );
        await state.addWallet(personalWallet);

        final persTx = TransactionItem(
          id: 'tx_pers_1',
          journalId: 'journal_default',
          walletId: 'w_pers_cash',
          categoryId: 'salary',
          type: TransactionType.income,
          amount: 200000,
          description: 'Gaji Bulanan',
          timestamp: DateTime.now(),
        );
        await state.addTransaction(persTx);

        // Verify Personal financial status
        expect(state.wallets.length, equals(1));
        expect(state.transactions.length, equals(1));
        expect(state.totalBalance, equals(500000.0)); // 300k + 200k

        // 3. Switch to Bisnis: Verify total balance and transactions are 0
        state.setActiveJournal('j_bisnis');
        expect(state.wallets, isEmpty);
        expect(state.transactions, isEmpty);
        expect(state.totalBalance, equals(0.0));

        // 4. In Bisnis: Add 1 wallet and 1 expense tx
        const bizWallet = Wallet(
          id: 'w_biz_bank',
          journalId: 'j_bisnis',
          name: 'Rekening Operasional Bisnis',
          type: WalletType.bank,
          balance: 10000000,
          currency: 'IDR',
        );
        await state.addWallet(bizWallet);

        // Add a category for Bisnis
        const bizCategory = CategoryItem(
          id: 'cat_biz_supply',
          journalId: 'j_bisnis',
          name: 'Pasokan Barang',
          icon: Icons.inventory_2_outlined,
          type: TransactionType.expense,
        );
        await state.createCategory(bizCategory);

        final bizTx = TransactionItem(
          id: 'tx_biz_1',
          journalId: 'j_bisnis',
          walletId: 'w_biz_bank',
          categoryId: 'cat_biz_supply',
          type: TransactionType.expense,
          amount: 2500000,
          description: 'Beli Bahan Baku',
          timestamp: DateTime.now(),
        );
        await state.addTransaction(bizTx);

        // Verify Bisnis financial status
        expect(state.wallets.length, equals(1));
        expect(state.transactions.length, equals(1));
        expect(state.totalBalance, equals(7500000.0)); // 10M - 2.5M
        expect(state.monthlyExpense, equals(2500000.0));
        expect(state.monthlyIncome, equals(0.0));

        // 5. Verify CSV export for Bisnis only contains Bisnis transaction
        final bizCsv = state.exportTransactionsAsCsv();
        expect(bizCsv, contains('Beli Bahan Baku'));
        expect(bizCsv, isNot(contains('Gaji Bulanan')));

        // 6. Switch back to Personal: Confirm Personal data is 100% untainted
        state.setActiveJournal('journal_default');
        expect(state.wallets.length, equals(1));
        expect(state.wallets.first.id, equals('w_pers_cash'));
        expect(state.transactions.length, equals(1));
        expect(state.transactions.first.id, equals('tx_pers_1'));
        expect(state.totalBalance, equals(500000.0));
        expect(state.monthlyIncome, equals(200000.0));
        expect(state.monthlyExpense, equals(0.0));

        final persCsv = state.exportTransactionsAsCsv();
        expect(persCsv, contains('Gaji Bulanan'));
        expect(persCsv, isNot(contains('Beli Bahan Baku')));
      });

      test('Journal Soft-Archival: Archived journal is excluded from active list but preserves history', () async {
        // Create secondary journal
        const tripJournal = JournalContext(
          id: 'j_trip',
          name: 'Liburan Bali 2026',
          description: 'Trip liburan',
          icon: Icons.flight_takeoff_outlined,
        );
        await state.createJournal(tripJournal);

        expect(state.journals.any((j) => j.id == 'j_trip'), isTrue);

        // Archive the journal
        await state.archiveJournal('j_trip');

        // Must disappear from active journals list
        expect(state.journals.any((j) => j.id == 'j_trip'), isFalse);

        // But accessible in allJournalsWithArchived
        expect(state.allJournalsWithArchived.any((j) => j.id == 'j_trip' && j.isArchived), isTrue);
      });
    });
  });
}
