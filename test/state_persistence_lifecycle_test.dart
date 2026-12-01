import 'dart:io';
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

  group('Step 3.5.6.14 — A. State Lifecycle Persistence Tests', () {
    test('Transactions, edits, and soft-deletes survive across RinariState instances on same DB', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      // 1. Instance A: initialize, create journal, wallet, and transactions
      final reposA = RinariRepositories.fromDatabase(db);
      final stateA = RinariState(repositories: reposA);
      await stateA.initialize();

      const wartegJournal = JournalContext(
        id: 'j_warteg',
        name: 'Usaha Warteg',
        description: 'Jurnal operasional warteg',
        icon: Icons.storefront_outlined,
      );
      await stateA.createJournal(wartegJournal);

      const wartegWallet = Wallet(
        id: 'w_warteg_cash',
        journalId: 'j_warteg',
        name: 'Kas Warteg',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      );
      await stateA.addWallet(wartegWallet);

      await stateA.createCategory(
        const CategoryItem(
          id: 'cat_custom_warteg_inc',
          journalId: 'j_warteg',
          name: 'Penjualan',
          type: TransactionType.income,
          icon: Icons.payments,
        ),
      );
      await stateA.createCategory(
        const CategoryItem(
          id: 'cat_custom_warteg_food',
          journalId: 'j_warteg',
          name: 'Bahan Baku',
          type: TransactionType.expense,
          icon: Icons.restaurant,
        ),
      );
      await stateA.createCategory(
        const CategoryItem(
          id: 'cat_custom_warteg_note',
          journalId: 'j_warteg',
          name: 'Catatan Operasional',
          type: TransactionType.note,
          icon: Icons.edit_note,
        ),
      );

      final now = DateTime.now().toUtc().subtract(const Duration(minutes: 10));
      final txIncome = TransactionItem(
        id: 'tx_lifecycle_inc',
        description: 'Omzet Makan Siang',
        amount: 300000,
        type: TransactionType.income,
        categoryId: 'cat_custom_warteg_inc',
        walletId: 'w_warteg_cash',
        journalId: 'j_warteg',
        timestamp: now,
      );
      final txExpense = TransactionItem(
        id: 'tx_lifecycle_exp',
        description: 'Belanja Sayur',
        amount: 120000,
        type: TransactionType.expense,
        categoryId: 'cat_custom_warteg_food',
        walletId: 'w_warteg_cash',
        journalId: 'j_warteg',
        timestamp: now.add(const Duration(minutes: 1)),
      );
      final txNote = TransactionItem(
        id: 'tx_lifecycle_note',
        description: 'Stok beras cukup 3 hari',
        amount: 0,
        type: TransactionType.note,
        categoryId: 'cat_custom_warteg_note',
        walletId: 'w_warteg_cash',
        journalId: 'j_warteg',
        timestamp: now.add(const Duration(minutes: 2)),
        isNote: true,
      );

      await stateA.addTransaction(txIncome);
      await stateA.addTransaction(txExpense);
      await stateA.addTransaction(txNote);

      expect(stateA.transactions.length, 3);
      expect(
        stateA.wallets.firstWhere((w) => w.id == 'w_warteg_cash').balance,
        680000.0, // 500000 + 300000 - 120000
      );

      // 2. Dispose Instance A without closing DB
      stateA.dispose();

      // 3. Instance B: initialize on same DB
      final reposB = RinariRepositories.fromDatabase(db);
      final stateB = RinariState(repositories: reposB);
      await stateB.initialize();
      stateB.setActiveJournal('j_warteg');

      expect(stateB.journals.any((j) => j.id == 'j_warteg'), isTrue);
      expect(stateB.transactions.length, 3);
      expect(
        stateB.transactions.map((t) => t.id).toSet(),
        {'tx_lifecycle_inc', 'tx_lifecycle_exp', 'tx_lifecycle_note'},
      );
      expect(
        stateB.wallets.firstWhere((w) => w.id == 'w_warteg_cash').balance,
        680000.0,
      );

      // 4. Edit expense and soft-delete income on Instance B
      final updatedExpense = txExpense.copyWith(
        description: 'Belanja Sayur & Lauk',
        amount: 150000,
      );
      await stateB.updateTransaction(updatedExpense);
      await stateB.deleteTransaction('tx_lifecycle_inc');

      expect(stateB.transactions.length, 2);
      expect(
        stateB.wallets.firstWhere((w) => w.id == 'w_warteg_cash').balance,
        350000.0, // 500000 - 150000
      );

      stateB.dispose();

      // 5. Instance C: verify edit and soft-delete persisted to SQLite
      final reposC = RinariRepositories.fromDatabase(db);
      final stateC = RinariState(repositories: reposC);
      await stateC.initialize();
      addTearDown(stateC.dispose);
      stateC.setActiveJournal('j_warteg');

      expect(stateC.transactions.length, 2);
      final reloadedExp = stateC.transactions.firstWhere((t) => t.id == 'tx_lifecycle_exp');
      expect(reloadedExp.description, 'Belanja Sayur & Lauk');
      expect(reloadedExp.amount, 150000.0);
      expect(stateC.transactions.any((t) => t.id == 'tx_lifecycle_inc'), isFalse);
      expect(
        stateC.wallets.firstWhere((w) => w.id == 'w_warteg_cash').balance,
        350000.0,
      );

      // Verify soft-deleted record still exists in SQLite with is_deleted = 1
      final deletedRow = await (db.select(db.transactionEntries)
            ..where((t) => t.id.equals('tx_lifecycle_inc')))
          .getSingleOrNull();
      expect(deletedRow, isNotNull);
      expect(deletedRow!.isDeleted, 1);
      expect(deletedRow.deletedAt, isNotNull);
    });
  });

  group('Step 3.5.6.14 — B. Disk Persistence Integration Tests', () {
    test('Transactions, multi-currency metadata, and balances survive full DB close & reopen on disk', () async {
      final tempDir = Directory.systemTemp.createTempSync('rinari_disk_persist_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/rinari_test.sqlite');

      // Session 1: write to disk SQLite
      final db1 = RinariDatabase(NativeDatabase(dbFile));
      var db1Closed = false;
      addTearDown(() async {
        if (!db1Closed) await db1.close();
      });
      final repos1 = RinariRepositories.fromDatabase(db1);
      final state1 = RinariState(repositories: repos1);
      await state1.initialize();

      const walletIdr = Wallet(
        id: 'w_disk_idr',
        journalId: 'journal_default',
        name: 'Dompet IDR',
        type: WalletType.cash,
        balance: 1000000,
        currency: 'IDR',
      );
      const walletMyr = Wallet(
        id: 'w_disk_myr',
        journalId: 'journal_default',
        name: 'Dompet MYR',
        type: WalletType.bank,
        balance: 500,
        currency: 'MYR',
      );
      const walletJpy = Wallet(
        id: 'w_disk_jpy',
        journalId: 'journal_default',
        name: 'Dompet JPY',
        type: WalletType.ewallet,
        balance: 10000,
        currency: 'JPY',
      );

      await repos1.wallets.createWallet(walletIdr);
      await repos1.wallets.createWallet(walletMyr);
      await repos1.wallets.createWallet(walletJpy);

      // Re-initialize a fresh state so wallets are loaded cleanly
      state1.dispose();
      final state1b = RinariState(repositories: RinariRepositories.fromDatabase(db1));
      await state1b.initialize();

      final now = DateTime.now().toUtc().subtract(const Duration(minutes: 10));
      await state1b.addTransactions([
        TransactionItem(
          id: 'tx_disk_idr',
          description: 'Makan Siang',
          amount: 45000,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: 'w_disk_idr',
          journalId: 'journal_default',
          timestamp: now,
        ),
        TransactionItem(
          id: 'tx_disk_myr',
          description: 'Bonus MYR',
          amount: 250,
          type: TransactionType.income,
          categoryId: 'gift',
          walletId: 'w_disk_myr',
          journalId: 'journal_default',
          timestamp: now.add(const Duration(seconds: 1)),
        ),
        TransactionItem(
          id: 'tx_disk_jpy',
          description: 'Ramen',
          amount: 1200,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: 'w_disk_jpy',
          journalId: 'journal_default',
          timestamp: now.add(const Duration(seconds: 2)),
        ),
      ]);

      state1b.dispose();
      await db1.close();
      db1Closed = true;

      // Session 2: reopen SQLite file from disk
      final db2 = RinariDatabase(NativeDatabase(dbFile));
      addTearDown(() async => await db2.close());
      final repos2 = RinariRepositories.fromDatabase(db2);
      final state2 = RinariState(repositories: repos2);
      await state2.initialize();
      addTearDown(state2.dispose);

      expect(state2.transactions.length, 3);
      expect(state2.wallets.firstWhere((w) => w.id == 'w_disk_idr').balance, 955000.0);
      expect(state2.wallets.firstWhere((w) => w.id == 'w_disk_myr').balance, 750.0);
      expect(state2.wallets.firstWhere((w) => w.id == 'w_disk_jpy').balance, 8800.0);

      // Verify raw currency_code stored in SQLite matches each wallet
      final rowIdr = await (db2.select(db2.transactionEntries)..where((t) => t.id.equals('tx_disk_idr'))).getSingle();
      final rowMyr = await (db2.select(db2.transactionEntries)..where((t) => t.id.equals('tx_disk_myr'))).getSingle();
      final rowJpy = await (db2.select(db2.transactionEntries)..where((t) => t.id.equals('tx_disk_jpy'))).getSingle();

      expect(rowIdr.originalCurrencyCode, 'IDR');
      expect(rowIdr.convertedCurrencyCode, 'IDR');
      expect(rowMyr.originalCurrencyCode, 'MYR');
      expect(rowMyr.convertedCurrencyCode, 'MYR');
      expect(rowJpy.originalCurrencyCode, 'JPY');
      expect(rowJpy.convertedCurrencyCode, 'JPY');
    });
  });

  group('Step 3.5.6.14 — C. Operation, Atomicity & Integrity Enforcement Tests', () {
    test('Batch addTransactions rolls back atomically on failure and leaves UI state untouched', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      final repos = RinariRepositories.fromDatabase(db);

      await repos.wallets.createWallet(
        const Wallet(
          id: 'w_atom_1',
          journalId: 'journal_default',
          name: 'Kas Utama',
          type: WalletType.cash,
          balance: 200000,
          currency: 'IDR',
        ),
      );

      final state = RinariState(repositories: repos);
      await state.initialize();
      addTearDown(state.dispose);

      final now = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      final validTx = TransactionItem(
        id: 'tx_batch_valid',
        description: 'Kopi',
        amount: 20000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_atom_1',
        journalId: 'journal_default',
        timestamp: now,
      );
      final invalidFkTx = TransactionItem(
        id: 'tx_batch_invalid_fk',
        description: 'Invalid Wallet',
        amount: 10000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'wallet_does_not_exist',
        journalId: 'journal_default',
        timestamp: now,
      );

      await expectLater(
        () => state.addTransactions([validTx, invalidFkTx]),
        throwsA(anything),
      );

      // Verify neither transaction was committed to SQLite (atomic rollback)
      final dbRows = await repos.transactions.getTransactions(includeDeleted: true);
      expect(dbRows, isEmpty);

      // Verify UI state & wallet balance were NOT polluted with fake success
      expect(state.transactions, isEmpty);
      expect(state.wallets.firstWhere((w) => w.id == 'w_atom_1').balance, 200000.0);
    });

    test('Single addTransaction failure (invalid category/wallet FK) leaves UI state clean', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());
      final repos = RinariRepositories.fromDatabase(db);

      await repos.wallets.createWallet(
        const Wallet(
          id: 'w_fk_1',
          journalId: 'journal_default',
          name: 'Kas FK',
          type: WalletType.cash,
          balance: 100000,
          currency: 'IDR',
        ),
      );

      final state = RinariState(repositories: repos);
      await state.initialize();
      addTearDown(state.dispose);

      final badCategoryTx = TransactionItem(
        id: 'tx_bad_cat',
        description: 'Mismatched Category Type',
        amount: 25000,
        type: TransactionType.expense,
        categoryId: 'salary', // INCOME category on EXPENSE transaction -> trigger abort!
        walletId: 'w_fk_1',
        journalId: 'journal_default',
        timestamp: DateTime.now().toUtc().subtract(const Duration(minutes: 5)),
      );

      await expectLater(
        () => state.addTransaction(badCategoryTx),
        throwsA(anything),
      );

      expect(state.transactions, isEmpty);
      expect(state.wallets.firstWhere((w) => w.id == 'w_fk_1').balance, 100000.0);
      expect(await repos.transactions.getTransactions(includeDeleted: true), isEmpty);
    });
  });

  group('Step 3.5.6.16 — Wallet & Category Persistence Repair Tests', () {
    test('A. Zero-delay sequencing: await addWallet -> await addCategory -> await addTransaction -> reload', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final stateA = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await stateA.initialize();

      const wallet = Wallet(
        id: 'w_zero_delay',
        journalId: 'journal_default',
        name: 'Dompet Kilat',
        type: WalletType.ewallet,
        balance: 300000,
        currency: 'IDR',
      );
      const category = CategoryItem(
        id: 'cat_zero_delay',
        journalId: 'journal_default',
        name: 'Jajan Sore',
        type: TransactionType.expense,
        icon: Icons.fastfood,
      );
      final tx = TransactionItem(
        id: 'tx_zero_delay',
        description: 'Martabak',
        amount: 45000,
        type: TransactionType.expense,
        categoryId: 'cat_zero_delay',
        walletId: 'w_zero_delay',
        journalId: 'journal_default',
        timestamp: DateTime.now().toUtc().subtract(const Duration(minutes: 2)),
      );

      // Zero delay between wallet, category, and transaction writes
      await stateA.addWallet(wallet);
      await stateA.addCategory(category);
      await stateA.addTransaction(tx);

      expect(stateA.wallets.any((w) => w.id == 'w_zero_delay'), isTrue);
      expect(stateA.categories.any((c) => c.id == 'cat_zero_delay'), isTrue);
      expect(stateA.transactions.any((t) => t.id == 'tx_zero_delay'), isTrue);
      expect(stateA.wallets.firstWhere((w) => w.id == 'w_zero_delay').balance, 255000.0);

      stateA.dispose();

      // Re-initialize new state instance on the same DB
      final stateB = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await stateB.initialize();
      addTearDown(stateB.dispose);

      expect(stateB.wallets.any((w) => w.id == 'w_zero_delay'), isTrue);
      expect(stateB.wallets.firstWhere((w) => w.id == 'w_zero_delay').balance, 255000.0);
      expect(stateB.categories.any((c) => c.id == 'cat_zero_delay'), isTrue);
      expect(stateB.transactions.any((t) => t.id == 'tx_zero_delay'), isTrue);
    });

    test('B. Failure safety: invalid wallet FK & duplicate category unique constraint do not pollute state', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      await state.initialize();
      addTearDown(state.dispose);

      final initialWalletsCount = state.wallets.length;
      final initialDefaultWalletId = state.defaultWalletIdOrNull;
      final initialCategoriesCount = state.categories.length;

      // 1. Wallet insert fails due to non-existent journal FK
      const badWallet = Wallet(
        id: 'w_bad_journal_fk',
        journalId: 'journal_does_not_exist',
        name: 'Dompet Gagal',
        type: WalletType.cash,
        balance: 50000,
        currency: 'IDR',
      );
      await expectLater(() => state.addWallet(badWallet), throwsA(anything));

      expect(state.wallets.length, initialWalletsCount);
      expect(state.wallets.any((w) => w.id == 'w_bad_journal_fk'), isFalse);
      expect(state.defaultWalletIdOrNull, initialDefaultWalletId);
      expect(await repos.wallets.getAllWallets(includeArchived: true), isEmpty);

      // 2. Category insert fails due to unique index (journal_id, name, type)
      // 'Makanan & Minuman' (EXPENSE) is already seeded in journal_default
      const duplicateCat = CategoryItem(
        id: 'cat_dup_food',
        journalId: 'journal_default',
        name: 'Makanan & Minuman',
        type: TransactionType.expense,
        icon: Icons.restaurant,
      );
      await expectLater(() => state.addCategory(duplicateCat), throwsA(anything));

      expect(state.categories.length, initialCategoriesCount);
      expect(state.categories.any((c) => c.id == 'cat_dup_food'), isFalse);
    });
  });
}
