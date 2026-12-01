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
import 'package:rinari_app/features/quick_capture/manual_entry_sheet.dart';
import 'package:rinari_app/features/quick_capture/quick_capture_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('Step 3.5.6.19.3.2 — Default Category Seeding & Backfill Tests', () {
    test('1. Creating a new journal atomically seeds 14 default categories in SQLite and RAM', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      const newJournal = JournalContext(
        id: 'j_warteg',
        name: 'Usaha Warteg',
        description: 'Pembukuan harian warteg',
        icon: Icons.storefront_outlined,
      );
      await state.createJournal(newJournal);

      expect(state.activeJournalId, 'j_warteg');
      expect(state.categories.length, 14);
      expect(
        state.categories.where((c) => c.type == TransactionType.expense).length,
        8,
      );
      expect(
        state.categories.where((c) => c.type == TransactionType.income).length,
        5,
      );
      expect(
        state.categories.where((c) => c.type == TransactionType.note).length,
        1,
      );
      expect(state.categories.any((c) => c.id == 'cat_j_warteg_food'), isTrue);
      expect(state.categories.any((c) => c.id == 'cat_j_warteg_other_income'), isTrue);
      expect(state.categories.any((c) => c.id == 'cat_j_warteg_thought'), isTrue);

      final dbCats = await state.repositories!.categories.getCategoriesByJournal('j_warteg');
      expect(dbCats.length, 14);
    });

    test('2 & 3. Idempotent backfill populates legacy journals without categories and never duplicates', () async {
      final tempDir = await Directory.systemTemp.createTemp('rinari_cat_backfill_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final dbFile = File('${tempDir.path}/backfill_test.sqlite');

      // Session 1: create DB, insert an active secondary journal directly via SQL WITHOUT categories
      // (simulating journals created on physical device prior to Step 3.5.6.19.3.2)
      final db1 = RinariDatabase(NativeDatabase(dbFile));
      const baseEpoch = 1715000000000;
      await db1.customStatement('''
        INSERT INTO journal_contexts (id, name, description, icon_code, color_value, is_default, is_archived, archived_at, created_at, updated_at)
        VALUES ('j_legacy_warteg', 'Usaha Warteg Lama', '', 'book', 4282548848, 0, 0, NULL, $baseEpoch, $baseEpoch);
      ''');
      await db1.customStatement('''
        INSERT INTO wallets (id, journal_id, name, type, currency_code, initial_balance, icon_code, color_value, reconciliation_status, is_archived, archived_at, created_at, updated_at)
        VALUES ('w_legacy_kas', 'j_legacy_warteg', 'Kas Usaha', 'CASH', 'IDR', 500000, 'account_balance_wallet', 4282548848, 'RESOLVED', 0, NULL, $baseEpoch, $baseEpoch);
      ''');
      await db1.close();

      // Session 2: reopen DB -> beforeOpen runs idempotent backfill automatically
      final db2 = RinariDatabase(NativeDatabase(dbFile));
      final repos2 = RinariRepositories.fromDatabase(db2);
      final catsAfterFirstOpen = await repos2.categories.getCategoriesByJournal('j_legacy_warteg');
      expect(catsAfterFirstOpen.length, 14);

      // Run backfill repeatedly -> zero duplicates, exact count preserved
      await db2.backfillMissingDefaultCategories();
      await db2.backfillMissingDefaultCategories();
      final state2 = RinariState(repositories: repos2);
      await state2.initialize();

      final catsAfterRepeat = await repos2.categories.getCategoriesByJournal('j_legacy_warteg');
      expect(catsAfterRepeat.length, 14);

      // Existing wallet remains untouched
      state2.setActiveJournal('j_legacy_warteg');
      expect(state2.wallets.firstWhere((w) => w.id == 'w_legacy_kas').balance, 500000);

      state2.dispose();
      await db2.close();
    });
  });

  group('Step 3.5.6.19.3.2 — State Validation & Negative Guard Tests', () {
    test('7 & 8. Rejects empty categoryId, cross-journal wallet/category, archived wallet, and type mismatch', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.createJournal(
        const JournalContext(
          id: 'j_sec',
          name: 'Jurnal Sekunder',
          description: '',
          icon: Icons.book_outlined,
        ),
      );

      await state.addWallet(
        const Wallet(
          id: 'w_sec_cash',
          journalId: 'j_sec',
          name: 'Kas Sekunder',
          type: WalletType.cash,
          balance: 100000,
          currency: 'IDR',
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_sec_archived',
          journalId: 'j_sec',
          name: 'Kas Arsip',
          type: WalletType.cash,
          balance: 50000,
          currency: 'IDR',
        ),
      );
      await state.archiveWallet('w_sec_archived');

      // Switch to default and create wallet there for cross-journal checks
      state.setActiveJournal('journal_default');
      await state.addWallet(
        const Wallet(
          id: 'w_def_cash',
          journalId: 'journal_default',
          name: 'Kas Default',
          type: WalletType.cash,
          balance: 200000,
          currency: 'IDR',
        ),
      );
      state.setActiveJournal('j_sec');

      final now = DateTime.now().toUtc().subtract(const Duration(minutes: 1));

      // 1. Empty categoryId rejected for financial transaction
      await expectLater(
        () => state.addTransaction(
          TransactionItem(
            id: 'tx_empty_cat',
            description: 'Empty Cat',
            amount: 10000,
            type: TransactionType.expense,
            categoryId: '',
            walletId: 'w_sec_cash',
            journalId: 'j_sec',
            timestamp: now,
          ),
        ),
        throwsArgumentError,
      );

      // 2. Empty walletId rejected for financial transaction
      await expectLater(
        () => state.addTransaction(
          TransactionItem(
            id: 'tx_empty_wallet',
            description: 'Empty Wallet',
            amount: 10000,
            type: TransactionType.expense,
            categoryId: 'cat_j_sec_food',
            walletId: '',
            journalId: 'j_sec',
            timestamp: now,
          ),
        ),
        throwsArgumentError,
      );

      // 3. Cross-journal wallet rejected
      await expectLater(
        () => state.addTransaction(
          TransactionItem(
            id: 'tx_cross_wallet',
            description: 'Cross Wallet',
            amount: 10000,
            type: TransactionType.expense,
            categoryId: 'cat_j_sec_food',
            walletId: 'w_def_cash',
            journalId: 'j_sec',
            timestamp: now,
          ),
        ),
        throwsArgumentError,
      );

      // 4. Cross-journal category rejected
      await expectLater(
        () => state.addTransaction(
          TransactionItem(
            id: 'tx_cross_cat',
            description: 'Cross Cat',
            amount: 10000,
            type: TransactionType.expense,
            categoryId: 'food', // belongs to journal_default, not j_sec
            walletId: 'w_sec_cash',
            journalId: 'j_sec',
            timestamp: now,
          ),
        ),
        throwsArgumentError,
      );

      // 5. Archived wallet rejected for new transactions
      await expectLater(
        () => state.addTransaction(
          TransactionItem(
            id: 'tx_archived_wallet',
            description: 'Archived Wallet',
            amount: 10000,
            type: TransactionType.expense,
            categoryId: 'cat_j_sec_food',
            walletId: 'w_sec_archived',
            journalId: 'j_sec',
            timestamp: now,
          ),
        ),
        throwsStateError,
      );

      // 6. Income/Expense category type mismatch rejected
      await expectLater(
        () => state.addTransaction(
          TransactionItem(
            id: 'tx_type_mismatch',
            description: 'Mismatch',
            amount: 10000,
            type: TransactionType.income,
            categoryId: 'cat_j_sec_food', // EXPENSE category
            walletId: 'w_sec_cash',
            journalId: 'j_sec',
            timestamp: now,
          ),
        ),
        throwsArgumentError,
      );

      expect(state.transactions, isEmpty);
      expect(state.wallets.firstWhere((w) => w.id == 'w_sec_cash').balance, 100000);
    });
  });

  group('Step 3.5.6.19.3.2 — Batch Scalability, Atomicity & Restart Persistence', () {
    for (final count in [1, 2, 4, 5, 10, 20]) {
      test('9, 10, 12. Dynamic batch of $count mixed income/expense transactions persists cleanly across restart on new journal', () async {
        final tempDir = await Directory.systemTemp.createTemp('rinari_batch_${count}_');
        addTearDown(() async {
          if (await tempDir.exists()) {
            await tempDir.delete(recursive: true);
          }
        });
        final dbFile = File('${tempDir.path}/batch_$count.sqlite');

        final db1 = RinariDatabase(NativeDatabase(dbFile));
        final state1 = RinariState(repositories: RinariRepositories.fromDatabase(db1));
        await state1.initialize();

        await state1.createJournal(
          const JournalContext(
            id: 'j_warteg',
            name: 'Usaha Warteg',
            description: '',
            icon: Icons.storefront_outlined,
          ),
        );
        await state1.addWallet(
          const Wallet(
            id: 'w_kas',
            journalId: 'j_warteg',
            name: 'Kas Usaha',
            type: WalletType.cash,
            balance: 500000,
            currency: 'IDR',
          ),
        );

        final baseTime = DateTime.now().toUtc().subtract(const Duration(minutes: 10));
        final batch = <TransactionItem>[];
        int expectedDelta = 0;

        for (int i = 0; i < count; i++) {
          final isIncome = i % 4 == 3 || (count == 2 && i == 1);
          final amount = isIncome ? 20000 : 5000;
          expectedDelta += isIncome ? amount : -amount;

          batch.add(
            TransactionItem(
              id: 'tx_batch_${count}_$i',
              description: isIncome ? 'Pemasukan $i' : 'Pengeluaran $i',
              amount: amount.toDouble(),
              type: isIncome ? TransactionType.income : TransactionType.expense,
              categoryId: isIncome ? 'cat_j_warteg_other_income' : 'cat_j_warteg_food',
              walletId: 'w_kas',
              journalId: 'j_warteg',
              timestamp: baseTime.add(Duration(seconds: i)),
            ),
          );
        }

        await state1.addTransactions(batch);
        expect(state1.transactions.length, count);
        expect(
          state1.wallets.firstWhere((w) => w.id == 'w_kas').balance,
          500000 + expectedDelta,
        );

        state1.dispose();
        await db1.close();

        // Reopen DB & verify restart persistence
        final db2 = RinariDatabase(NativeDatabase(dbFile));
        addTearDown(() async => await db2.close());
        final state2 = RinariState(repositories: RinariRepositories.fromDatabase(db2));
        await state2.initialize();
        addTearDown(state2.dispose);

        state2.setActiveJournal('j_warteg');
        expect(state2.transactions.length, count);
        expect(
          state2.wallets.firstWhere((w) => w.id == 'w_kas').balance,
          500000 + expectedDelta,
        );
      });
    }

    test('11. Atomic rollback: mid-batch failure at item 10 of 20 commits zero rows and leaves wallet balance unchanged', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.createJournal(
        const JournalContext(
          id: 'j_atom',
          name: 'Jurnal Atomik',
          description: '',
          icon: Icons.book_outlined,
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_atom',
          journalId: 'j_atom',
          name: 'Kas Atom',
          type: WalletType.cash,
          balance: 500000,
          currency: 'IDR',
        ),
      );

      final now = DateTime.now().toUtc().subtract(const Duration(minutes: 5));
      final batch = List.generate(20, (i) {
        final isBad = i == 9; // Mid-batch failure at item #10
        return TransactionItem(
          id: 'tx_mid_fail_$i',
          description: 'Item $i',
          amount: 10000,
          type: TransactionType.expense,
          categoryId: isBad ? 'cat_j_atom_salary' : 'cat_j_atom_food', // salary is INCOME!
          walletId: 'w_atom',
          journalId: 'j_atom',
          timestamp: now.add(Duration(seconds: i)),
        );
      });

      await expectLater(() => state.addTransactions(batch), throwsArgumentError);

      expect(state.transactions, isEmpty);
      expect(state.wallets.firstWhere((w) => w.id == 'w_atom').balance, 500000);
      final dbRows = await state.repositories!.transactions.getTransactions(includeDeleted: true);
      expect(dbRows, isEmpty);
    });
  });

  group('Step 3.5.6.19.3.2 — QuickCaptureSheet & ManualEntrySheet New Journal Widget Tests', () {
    testWidgets('4 & 10. QuickCaptureSheet saves 4 mixed transactions (3 expenses + 1 income) on newly created Usaha Warteg journal without FK error', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      // Reproduce exact user flow: create new journal -> add wallet -> open QuickCapture
      await state.createJournal(
        const JournalContext(
          id: 'j_warteg_qc',
          name: 'Usaha Warteg',
          description: '',
          icon: Icons.storefront_outlined,
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_kas_usaha',
          journalId: 'j_warteg_qc',
          name: 'Kas Usaha',
          type: WalletType.cash,
          balance: 500000,
          currency: 'IDR',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => QuickCaptureSheet(state: state),
                ),
                child: const Text('Buka Quick Capture'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Quick Capture'));
      await tester.pumpAndSettle();

      // 3 expenses + 1 income (also includes 'usaha' keyword -> 'business' mapped cleanly to income fallback!)
      const input = 'Beli sayur 20rb dan beli ayam 25rb dan bayar parkir 5rb dan untung usaha masuk 200rb';
      await tester.enterText(find.byType(TextField), input);
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      expect(find.text('Simpan 4 Catatan'), findsOneWidget);
      await tester.tap(find.text('Simpan 4 Catatan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Gagal menyimpan transaksi'), findsNothing);
      expect(find.textContaining('4 catatan berhasil disimpan'), findsOneWidget);
      expect(state.transactions.length, 4);
      // 500,000 - 20,000 - 25,000 - 5,000 + 200,000 = 650,000
      expect(state.wallets.firstWhere((w) => w.id == 'w_kas_usaha').balance, 650000);
    });

    testWidgets('7. QuickCaptureSheet blocks saving with explicit error when typed category is unavailable', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      await db.customStatement("DELETE FROM categories WHERE journal_id = 'journal_default' AND type = 'INCOME';");
      final repos = RinariRepositories.fromDatabase(db);
      await repos.wallets.createWallet(
        const Wallet(
          id: 'w_def_test',
          journalId: 'journal_default',
          name: 'Kas',
          type: WalletType.cash,
          balance: 100000,
          currency: 'IDR',
        ),
      );
      final dbState = RinariState(repositories: repos);
      await dbState.initialize();
      addTearDown(dbState.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => QuickCaptureSheet(state: dbState),
                ),
                child: const Text('Buka Quick Capture'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Buka Quick Capture'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Gaji masuk 500rb');
      await tester.tap(find.text('Proses Masukan'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Simpan Catatan'));
      await tester.pumpAndSettle();

      expect(find.textContaining('tidak tersedia di jurnal aktif'), findsOneWidget);
      expect(dbState.transactions, isEmpty);
    });

    testWidgets('5 & 6. ManualEntrySheet filters income/expense categories cleanly and persists both on newly created journal', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      await state.initialize();
      addTearDown(state.dispose);

      await state.createJournal(
        const JournalContext(
          id: 'j_warteg_manual',
          name: 'Usaha Warteg',
          description: '',
          icon: Icons.storefront_outlined,
        ),
      );
      await state.addWallet(
        const Wallet(
          id: 'w_manual_kas',
          journalId: 'j_warteg_manual',
          name: 'Kas Usaha',
          type: WalletType.cash,
          balance: 500000,
          currency: 'IDR',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => ManualEntrySheet(state: state),
                ),
                child: const Text('Buka Manual'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Open ManualEntrySheet -> record EXPENSE
      await tester.tap(find.text('Buka Manual'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Belanja Sayur');
      await tester.enterText(find.byType(TextField).at(1), '50000');
      await tester.tap(find.text('Simpan Transaksi'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 1);
      expect(state.transactions.first.type, TransactionType.expense);
      expect(state.transactions.first.categoryId, 'cat_j_warteg_manual_shopping');
      expect(
        state.categories
            .firstWhere((c) => c.id == state.transactions.first.categoryId)
            .type,
        TransactionType.expense,
      );

      // 2. Re-open ManualEntrySheet -> switch to Pemasukan, verify INCOME category selected & saved
      await tester.tap(find.text('Buka Manual'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pemasukan'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Omzet Siang');
      await tester.enterText(find.byType(TextField).at(1), '200000');
      await tester.tap(find.text('Simpan Transaksi'));
      await tester.pumpAndSettle();

      expect(state.transactions.length, 2);
      expect(state.transactions.first.type, TransactionType.income);
      expect(state.transactions.first.categoryId, 'cat_j_warteg_manual_salary');
      expect(state.wallets.firstWhere((w) => w.id == 'w_manual_kas').balance, 650000);
    });
  });
}
