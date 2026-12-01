import 'dart:io';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';

void main() {
  group('Repository CRUD & Financial Integrity Integration Tests (Step 3.4)', () {
    late RinariDatabase db;
    late CategoryRepository categoryRepo;
    late JournalRepository journalRepo;
    late WalletRepository walletRepo;
    late TransactionRepository txRepo;
    late ExchangeRateRepository rateRepo;
    late QuarantineRepository quarantineRepo;
    late AuditRepository auditRepo;

    setUpAll(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    setUp(() async {
      db = RinariDatabase(NativeDatabase.memory());
      categoryRepo = DriftCategoryRepository(db);
      journalRepo = DriftJournalRepository(db);
      walletRepo = DriftWalletRepository(db);
      txRepo = DriftTransactionRepository(db);
      rateRepo = DriftExchangeRateRepository(db);
      quarantineRepo = DriftQuarantineRepository(db);
      auditRepo = DriftAuditRepository(db);

      // Trigger initial connection and migrations
      await db.customSelect('SELECT 1').get();
    });

    tearDown(() async {
      await db.close();
    });

    test('1. CategoryRepository reads seeded categories and supports CRUD', () async {
      // 14 Default categories seeded on onCreate
      final categories = await categoryRepo.getAllCategories();
      expect(categories.length, 14);

      // Filter by type
      final expenses = await categoryRepo.getAllCategories(type: TransactionType.expense);
      expect(expenses.length, 8);
      final incomes = await categoryRepo.getAllCategories(type: TransactionType.income);
      expect(incomes.length, 5);
      final notes = await categoryRepo.getAllCategories(type: TransactionType.note);
      expect(notes.length, 1);

      // Create custom category
      const customCat = CategoryItem(
        id: 'bonus_custom',
        name: 'Bonus Tahunan',
        icon: Icons.card_giftcard_outlined,
        type: TransactionType.income,
      );
      await categoryRepo.createCategory(customCat);

      final fetched = await categoryRepo.getCategoryById('bonus_custom');
      expect(fetched, isNotNull);
      expect(fetched!.name, 'Bonus Tahunan');

      // Update category
      const updatedCat = CategoryItem(
        id: 'bonus_custom',
        name: 'Bonus Tahunan & THR',
        icon: Icons.card_giftcard_outlined,
        type: TransactionType.income,
      );
      await categoryRepo.updateCategory(updatedCat);

      final updatedFetched = await categoryRepo.getCategoryById('bonus_custom');
      expect(updatedFetched!.name, 'Bonus Tahunan & THR');
    });

    test('2. JournalRepository creates journals and manages default journal atomically', () async {
      const journal1 = JournalContext(
        id: 'j_pribadi',
        name: 'Jurnal Pribadi',
        description: 'Keuangan sehari-hari',
        icon: Icons.person_outline,
        isDefault: true,
      );
      await journalRepo.createJournal(journal1);

      const journal2 = JournalContext(
        id: 'j_usaha',
        name: 'Jurnal Bisnis',
        description: 'Usaha sampingan',
        icon: Icons.business_center_outlined,
        isDefault: false,
      );
      await journalRepo.createJournal(journal2);

      var defaultJournal = await journalRepo.getDefaultJournal();
      expect(defaultJournal, isNotNull);
      expect(defaultJournal!.id, 'j_pribadi');

      // Set journal2 as default -> journal1 must be reset to is_default = 0
      await journalRepo.setDefaultJournal('j_usaha');

      defaultJournal = await journalRepo.getDefaultJournal();
      expect(defaultJournal!.id, 'j_usaha');

      final oldDefault = await journalRepo.getJournalById('j_pribadi');
      expect(oldDefault!.isDefault, false);
    });

    test('3. WalletRepository and calculated balance without transactions', () async {
      const wallet = Wallet(
        id: 'w_bca',
        name: 'BCA Tabungan',
        type: WalletType.bank,
        balance: 500000.0,
        currency: 'IDR',
      );
      await walletRepo.createWallet(wallet, initialBalance: 500000);

      final fetched = await walletRepo.getWalletById('w_bca');
      expect(fetched, isNotNull);
      expect(fetched!.balance, 500000.0);

      final balance = await walletRepo.getCalculatedBalance('w_bca');
      expect(balance, 500000);

      // Archive wallet
      await walletRepo.archiveWallet('w_bca');
      var activeWallets = await walletRepo.getAllWallets(includeArchived: false);
      expect(activeWallets.any((w) => w.id == 'w_bca'), isFalse);

      var allWallets = await walletRepo.getAllWallets(includeArchived: true);
      expect(allWallets.firstWhere((w) => w.id == 'w_bca').isArchived, isTrue);

      // Unarchive wallet
      await walletRepo.unarchiveWallet('w_bca');
      activeWallets = await walletRepo.getAllWallets(includeArchived: false);
      expect(activeWallets.any((w) => w.id == 'w_bca'), isTrue);
    });

    test('4. TransactionRepository enforces financial ledger math (Expense, Income, Note)', () async {
      // Setup Journal & Wallet
      const journal = JournalContext(
        id: 'j_ledger',
        name: 'Jurnal Kas',
        description: 'Ledger',
        icon: Icons.book_outlined,
        isDefault: true,
      );
      await journalRepo.createJournal(journal);

      const wallet = Wallet(
        id: 'w_cash_ledger',
        name: 'Kas Tunai',
        type: WalletType.cash,
        balance: 100000.0, // Saldo awal 100,000
        currency: 'IDR',
      );
      await walletRepo.createWallet(wallet, initialBalance: 100000);

      final now = DateTime.utc(2026, 5, 10, 10, 0);

      // 1. Tambah Expense 25,000 (Makan)
      final txExpense = TransactionItem(
        id: 'tx_exp_food',
        description: 'Makan Siang',
        amount: 25000.0,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_cash_ledger',
        journalId: 'journal_default',
        timestamp: now,
      );
      await txRepo.createTransaction(txExpense);

      // Saldo harus menjadi: 100,000 - 25,000 = 75,000
      var currentBalance = await txRepo.calculateWalletBalance('w_cash_ledger');
      expect(currentBalance, 75000);

      // 2. Tambah Income 50,000 (Freelance)
      final txIncome = TransactionItem(
        id: 'tx_inc_free',
        description: 'Tip Desain',
        amount: 50000.0,
        type: TransactionType.income,
        categoryId: 'freelance',
        walletId: 'w_cash_ledger',
        journalId: 'journal_default',
        timestamp: now.add(const Duration(hours: 1)),
      );
      await txRepo.createTransaction(txIncome);

      // Saldo harus menjadi: 75,000 + 50,000 = 125,000
      currentBalance = await txRepo.calculateWalletBalance('w_cash_ledger');
      expect(currentBalance, 125000);

      // 3. Tambah NOTE (Catatan Reflektif)
      final txNote = TransactionItem(
        id: 'tx_note_quote',
        description: 'Hari yang produktif',
        amount: 0.0,
        type: TransactionType.note,
        categoryId: '',
        walletId: '',
        journalId: 'journal_default',
        timestamp: now.add(const Duration(hours: 2)),
        isNote: true,
      );
      await txRepo.createTransaction(txNote);

      // Saldo harus TETAP 125,000 (NOTE tidak boleh memengaruhi saldo)
      currentBalance = await txRepo.calculateWalletBalance('w_cash_ledger');
      expect(currentBalance, 125000);

      // 4. Soft-delete Expense 25,000
      await txRepo.softDeleteTransaction('tx_exp_food');

      // Saldo harus PULIH menjadi: 100,000 + 50,000 = 150,000
      currentBalance = await txRepo.calculateWalletBalance('w_cash_ledger');
      expect(currentBalance, 150000);

      // Transaksi terhapus tidak muncul di list aktif
      var activeTxs = await txRepo.getTransactions(walletId: 'w_cash_ledger');
      expect(activeTxs.any((t) => t.id == 'tx_exp_food'), isFalse);

      var allTxs = await txRepo.getTransactions(walletId: 'w_cash_ledger', includeDeleted: true);
      expect(allTxs.any((t) => t.id == 'tx_exp_food'), isTrue);

      // 5. Restore Expense 25,000
      await txRepo.restoreTransaction('tx_exp_food');

      // Saldo kembali terpotong menjadi 125,000
      currentBalance = await txRepo.calculateWalletBalance('w_cash_ledger');
      expect(currentBalance, 125000);
    });

    test('5. Multi-currency transaction preserves integer amounts and affects wallet via convertedAmount', () async {
      const journal = JournalContext(
        id: 'j_multicurrency',
        name: 'Jurnal Global',
        description: 'Multi currency',
        icon: Icons.book_outlined,
        isDefault: true,
      );
      await journalRepo.createJournal(journal);

      const wallet = Wallet(
        id: 'w_idr_multi',
        name: 'Dompet Rupiah',
        type: WalletType.bank,
        balance: 1000000.0, // 1,000,000 IDR
        currency: 'IDR',
      );
      await walletRepo.createWallet(wallet, initialBalance: 1000000);

      final now = DateTime.utc(2026, 5, 10, 11, 0);

      // Simpan kurs historis melalui rateRepo
      final exchangeRate = ExchangeRate(
        id: 'rate_usd_idr_test',
        baseCurrency: 'USD',
        targetCurrency: 'IDR',
        rateScaled: 1600000000000,
        effectiveDate: now,
        createdAt: now,
      );
      await rateRepo.createRate(exchangeRate);

      final latestRate = await rateRepo.getLatestRate('USD', 'IDR');
      expect(latestRate, isNotNull);
      expect(latestRate!.rateScaled, 1600000000000);
      expect(latestRate.rate, 16000.0);

      // Buat transaksi 10 USD dengan kurs 16,000 IDR (convertedAmount = 160,000 IDR)
      final txUsd = TransactionItem(
        id: 'tx_usd_subscription',
        description: 'Hosting Server USD',
        amount: 10.0,
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: 'w_idr_multi',
        journalId: 'journal_default',
        timestamp: now,
      );

      await txRepo.createTransaction(
        txUsd,
        originalCurrencyCode: 'USD',
        convertedCurrencyCode: 'IDR',
        exchangeRateScaled: 1600000000000,
        convertedAmount: 160000,
      );

      // Saldo dompet IDR harus terpotong tepat 160,000 IDR: 1,000,000 - 160,000 = 840,000 IDR
      final balance = await txRepo.calculateWalletBalance('w_idr_multi');
      expect(balance, 840000);
    });

    test('6. System Adjustment & Reversal Transaction Flow', () async {
      const journal = JournalContext(
        id: 'j_adj',
        name: 'Jurnal Adjustment',
        description: 'Penyesuaian',
        icon: Icons.book_outlined,
        isDefault: true,
      );
      await journalRepo.createJournal(journal);

      const wallet = Wallet(
        id: 'w_adj',
        name: 'Dompet Selisih',
        type: WalletType.cash,
        balance: 200000.0,
        currency: 'IDR',
      );
      await walletRepo.createWallet(wallet, initialBalance: 200000);

      final now = DateTime.utc(2026, 5, 10, 12, 0);

      // 1. Buat transaksi penyesuaian sistem (INCOME 50,000)
      await txRepo.createSystemAdjustment(
        id: 'tx_adj_1',
        walletId: 'w_adj',
        journalId: 'journal_default',
        categoryId: 'salary',
        type: TransactionType.income,
        amount: 50000,
        currencyCode: 'IDR',
        timestamp: now,
        description: 'Penyesuaian Kas Lebih',
      );

      var balance = await txRepo.calculateWalletBalance('w_adj');
      expect(balance, 250000);

      // 2. Buat reversal atomik untuk tx_adj_1
      final reversalTime = DateTime.utc(2026, 5, 10, 12, 30);
      await txRepo.createReversal(
        targetTransactionId: 'tx_adj_1',
        reversalTransactionId: 'tx_rev_1',
        timestamp: reversalTime,
        description: 'Pembalikan Selisih Kas',
      );

      // Target transaksi penyesuaian otomatis is_reversed = 1
      final targetRow = await (db.select(db.transactionEntries)..where((t) => t.id.equals('tx_adj_1'))).getSingle();
      expect(targetRow.isReversed, 1);

      // Saldo otomatis kembali ke 200,000 (INCOME 50k + REVERSAL EXPENSE 50k = 0 net)
      balance = await txRepo.calculateWalletBalance('w_adj');
      expect(balance, 200000);

      // 3. Trigger mencegah duplikasi reversal
      expect(
        () async => await txRepo.createReversal(
          targetTransactionId: 'tx_adj_1',
          reversalTransactionId: 'tx_rev_duplicate',
          timestamp: reversalTime.add(const Duration(minutes: 5)),
        ),
        throwsA(anything),
      );
    });

    test('7. QuarantineRepository lifecycle (Insert, Recover, Discard)', () async {
      const journal = JournalContext(
        id: 'j_quarantine',
        name: 'Jurnal Karantina',
        description: 'Karantina',
        icon: Icons.book_outlined,
        isDefault: true,
      );
      await journalRepo.createJournal(journal);

      const wallet = Wallet(
        id: 'w_quarantine',
        name: 'Dompet Karantina',
        type: WalletType.cash,
        balance: 100000.0,
        currency: 'IDR',
      );
      await walletRepo.createWallet(wallet, initialBalance: 100000);

      final now = DateTime.utc(2026, 5, 10, 13, 0);

      // 1. Sisipkan item karantina
      final qItem = QuarantinedTransaction(
        id: 'q_legacy_01',
        legacyTransactionId: 'leg_v0_01',
        walletId: 'w_quarantine',
        journalId: 'journal_default',
        categoryId: 'food',
        type: TransactionType.expense,
        amount: 35000,
        originalCurrencyCode: 'IDR',
        description: 'Makan Siang Lawas',
        rawInputText: 'makan siang 35k',
        quarantineReason: 'Missing timestamp metadata',
        quarantinedAt: now,
      );
      await quarantineRepo.insertQuarantine(qItem);

      var qList = await quarantineRepo.getQuarantined(status: QuarantineStatus.quarantined);
      expect(qList.length, 1);
      expect(qList.first.id, 'q_legacy_01');

      // 2. Pulihkan (Recover) karantina secara atomik (provenans description wajib identik)
      final recoveredTx = TransactionItem(
        id: 'tx_recovered_01',
        description: 'Makan Siang Lawas',
        amount: 35000.0,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_quarantine',
        journalId: 'journal_default',
        timestamp: now,
        rawInputText: 'makan siang 35k',
      );

      await quarantineRepo.recoverQuarantine(
        quarantineId: 'q_legacy_01',
        recoveredTx: recoveredTx,
        resolvedBy: 'auditor_rinari',
      );

      // Transaksi masuk ke transactions
      final txInDb = await txRepo.getTransactionById('tx_recovered_01');
      expect(txInDb, isNotNull);
      expect(txInDb!.amount, 35000.0);

      // Status karantina berubah menjadi RECOVERED
      final qRecovered = await quarantineRepo.getById('q_legacy_01');
      expect(qRecovered!.status, QuarantineStatus.recovered);
      expect(qRecovered.resolvedTransactionId, 'tx_recovered_01');
      expect(qRecovered.resolvedBy, 'auditor_rinari');

      // 3. Sisipkan item kedua dan Discard
      final qItem2 = QuarantinedTransaction(
        id: 'q_legacy_02',
        legacyTransactionId: 'leg_v0_02',
        walletId: 'w_quarantine',
        journalId: 'j_quarantine',
        categoryId: 'food',
        type: TransactionType.expense,
        amount: 10000,
        originalCurrencyCode: 'IDR',
        description: 'Kopi Basi',
        quarantineReason: 'Data duplikat rusak',
        quarantinedAt: now,
      );
      await quarantineRepo.insertQuarantine(qItem2);

      await quarantineRepo.discardQuarantine(
        quarantineId: 'q_legacy_02',
        resolvedBy: 'auditor_rinari',
        discardReason: 'Duplikat tidak sah',
      );

      final qDiscarded = await quarantineRepo.getById('q_legacy_02');
      expect(qDiscarded!.status, QuarantineStatus.discarded);
      expect(qDiscarded.resolvedTransactionId, isNull);
    });

    test('8. AuditRepository tracks system mutations', () async {
      // Buat jurnal dan dompet untuk memicu trigger audit insert
      const journal = JournalContext(
        id: 'j_audit_test',
        name: 'Jurnal Audit',
        description: 'Testing audit ledger',
        icon: Icons.book_outlined,
        isDefault: false,
      );
      await journalRepo.createJournal(journal);

      const wallet = Wallet(
        id: 'w_audit_test',
        name: 'Dompet Audit',
        type: WalletType.cash,
        balance: 50000.0,
        currency: 'IDR',
      );
      await walletRepo.createWallet(wallet, initialBalance: 50000);

      // Audit repository harus mencatat journal insert + 14 seeded category inserts + wallet insert
      final auditEvents = await auditRepo.getAuditEvents(limit: 50);
      expect(auditEvents.length, 16);
      expect(
        auditEvents.where((e) => e.entityType == 'CATEGORY' && e.action == 'INSERT').length,
        14,
      );

      final journalAudit = await auditRepo.getAuditEvents(entityType: 'JOURNAL', entityId: 'j_audit_test');
      expect(journalAudit.length, 1);
      expect(journalAudit.first.action, 'INSERT');
      expect(journalAudit.first.payloadJson, contains('Jurnal Audit'));

      final walletAudit = await auditRepo.getAuditEvents(entityType: 'WALLET', entityId: 'w_audit_test');
      expect(walletAudit.length, 1);
      expect(walletAudit.first.action, 'INSERT');
      expect(walletAudit.first.payloadJson, contains('Dompet Audit'));
    });

    test('9. Database transactions guarantee atomic rollback on failure', () async {
      const journal = JournalContext(
        id: 'j_rollback',
        name: 'Jurnal Rollback',
        description: 'Test',
        icon: Icons.book_outlined,
        isDefault: false,
      );

      try {
        await db.transaction(() async {
          await journalRepo.createJournal(journal);
          // Sengaja melempar exception di dalam transaksi
          throw Exception('SIMULATED_TRANSACTION_FAILURE');
        });
      } catch (e) {
        expect(e.toString(), contains('SIMULATED_TRANSACTION_FAILURE'));
      }

      // Jurnal harus tidak tersimpan akibat rollback
      final fetched = await journalRepo.getJournalById('j_rollback');
      expect(fetched, isNull);
    });

    test('10. Trigger enforcement through repositories (Category mismatch throws)', () async {
      const journal = JournalContext(
        id: 'j_security',
        name: 'Jurnal Security',
        description: 'Test',
        icon: Icons.book_outlined,
        isDefault: false,
      );
      await journalRepo.createJournal(journal);

      const wallet = Wallet(
        id: 'w_security',
        name: 'Dompet Security',
        type: WalletType.cash,
        balance: 100000.0,
        currency: 'IDR',
      );
      await walletRepo.createWallet(wallet, initialBalance: 100000);

      // Kategori 'salary' bertipe INCOME. Mencoba membuat transaksi EXPENSE dengan kategori salary harus dicegat trigger!
      final badTx = TransactionItem(
        id: 'tx_bad_type',
        description: 'Invalid Expense with Salary Category',
        amount: 20000.0,
        type: TransactionType.expense,
        categoryId: 'salary',
        walletId: 'w_security',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 5, 10, 15, 0),
      );

      expect(
        () async => await txRepo.createTransaction(badTx),
        throwsA(predicate((e) => e.toString().contains('CATEGORY_TYPE_MISMATCH'))),
      );
    });

    test('11. Database close and reopen persistence with repositories', () async {
      final tempDir = await Directory.systemTemp.createTemp('rinari_persistence_test_');
      final dbFile = File('${tempDir.path}/persistence_test.db');

      // 1. Buka database pertama dan tulis data
      var fileDb = RinariDatabase(NativeDatabase(dbFile));
      var fileJournalRepo = DriftJournalRepository(fileDb);
      var fileWalletRepo = DriftWalletRepository(fileDb);

      const journal = JournalContext(
        id: 'j_persist',
        name: 'Jurnal Persisten',
        description: 'Persistensi',
        icon: Icons.book_outlined,
        isDefault: true,
      );
      await fileJournalRepo.createJournal(journal);

      const wallet = Wallet(
        id: 'w_persist',
        name: 'Dompet Persisten',
        type: WalletType.bank,
        balance: 750000.0,
        currency: 'IDR',
      );
      await fileWalletRepo.createWallet(wallet, initialBalance: 750000);

      // Tutup database
      await fileDb.close();

      // 2. Buka kembali file database yang sama
      fileDb = RinariDatabase(NativeDatabase(dbFile));
      fileJournalRepo = DriftJournalRepository(fileDb);
      fileWalletRepo = DriftWalletRepository(fileDb);

      final fetchedJournal = await fileJournalRepo.getJournalById('j_persist');
      expect(fetchedJournal, isNotNull);
      expect(fetchedJournal!.name, 'Jurnal Persisten');

      final fetchedWallet = await fileWalletRepo.getWalletById('w_persist');
      expect(fetchedWallet, isNotNull);
      expect(fetchedWallet!.balance, 750000.0);

      await fileDb.close();
      await tempDir.delete(recursive: true);
    });
  });
}
