import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/models/quarantined_transaction.dart';
import 'package:rinari_app/core/repositories/mappers/transaction_mapper.dart';
import 'package:rinari_app/core/repositories/rinari_repositories.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/theme/rinari_theme.dart';
import 'package:rinari_app/core/widgets/rinari_balance_card.dart';
import 'package:rinari_app/features/journal/transaction_detail_sheet.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('id_ID', null);
  });

  group('Stage B Batch 2 — M-B-01: Wallet Currency Consistency', () {
    test('1. Rejects moving transaction from IDR wallet to USD wallet in SQLite mode without changing balances', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      await state.initialize();

      await state.addWallet(const Wallet(
        id: 'w_idr_b2',
        journalId: 'journal_default',
        name: 'Dompet IDR',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      ));
      await state.addWallet(const Wallet(
        id: 'w_usd_b2',
        journalId: 'journal_default',
        name: 'Dompet USD',
        type: WalletType.bank,
        balance: 100,
        currency: 'USD',
      ));

      final tx = TransactionItem(
        id: 'tx_idr_move_block',
        description: 'Makan Siang',
        amount: 50000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_idr_b2',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 5, 10, 12, 0),
      );
      await state.addTransaction(tx);

      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_b2').balance, 450000.0);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_usd_b2').balance, 100.0);

      await expectLater(
        () => state.updateTransaction(tx.copyWith(walletId: 'w_usd_b2')),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('TX_WALLET_CURRENCY_MISMATCH'),
          ),
        ),
      );

      // RAM & SQLite balances and transaction wallet must remain untouched
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_idr_b2').balance, 450000.0);
      expect(state.allWalletsGlobal.firstWhere((w) => w.id == 'w_usd_b2').balance, 100.0);
      expect(state.transactions.firstWhere((t) => t.id == 'tx_idr_move_block').walletId, 'w_idr_b2');
      expect(await repos.transactions.calculateWalletBalance('w_idr_b2'), 450000);
      expect(await repos.transactions.calculateWalletBalance('w_usd_b2'), 100);
      final row = await repos.transactions.getTransactionById('tx_idr_move_block');
      expect(row?.walletId, 'w_idr_b2');
      expect(row?.originalCurrencyCode, 'IDR');
      expect(row?.convertedCurrencyCode, 'IDR');
    });

    test('2. Rejects moving transaction from IDR wallet to USD wallet in in-memory mode without changing balances', () async {
      final state = RinariState();
      await state.addWallet(const Wallet(
        id: 'w_mem_usd',
        journalId: 'journal_default',
        name: 'PayPal USD',
        type: WalletType.ewallet,
        balance: 200,
        currency: 'USD',
      ));

      final idrWallet = state.activeWallets.firstWhere((w) => w.currency == 'IDR');
      final initialIdr = idrWallet.balance;

      final tx = TransactionItem(
        id: 'tx_mem_idr',
        description: 'Kopi Tunai',
        amount: 25000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: idrWallet.id,
        journalId: state.activeJournalId,
        timestamp: DateTime.utc(2026, 5, 10, 9, 0),
      );
      await state.addTransaction(tx);

      expect(state.activeWallets.firstWhere((w) => w.id == idrWallet.id).balance, initialIdr - 25000);

      await expectLater(
        () => state.updateTransaction(tx.copyWith(walletId: 'w_mem_usd')),
        throwsA(
          isA<ArgumentError>().having(
            (e) => e.message.toString(),
            'message',
            contains('TX_WALLET_CURRENCY_MISMATCH'),
          ),
        ),
      );

      expect(state.activeWallets.firstWhere((w) => w.id == idrWallet.id).balance, initialIdr - 25000);
      expect(state.activeWallets.firstWhere((w) => w.id == 'w_mem_usd').balance, 200.0);
      expect(state.transactions.firstWhere((t) => t.id == 'tx_mem_idr').walletId, idrWallet.id);
    });

    test('3. TransactionMapper round-trip preserves originalCurrencyCode, convertedCurrencyCode, convertedAmount, and exchangeRateScaled', () {
      final ts = DateTime.utc(2026, 5, 10, 14, 0).millisecondsSinceEpoch;
      final entry = TransactionEntry(
        id: 'tx_rt_usd_idr',
        walletId: 'w_idr',
        journalId: 'journal_default',
        categoryId: 'bills',
        type: 'EXPENSE',
        amount: 10,
        convertedAmount: 160000,
        originalCurrencyCode: 'USD',
        convertedCurrencyCode: 'IDR',
        exchangeRateScaled: 1600000000000,
        timestamp: ts,
        timezoneName: 'UTC',
        timezoneOffsetMinutes: 0,
        description: 'Cloud Hosting',
        rawInputText: 'hosting \$10',
        syncStatus: 'PENDING',
        isNote: 0,
        isSystemAdjustment: 0,
        isReversal: 0,
        reversalOfTransactionId: null,
        isReversed: 0,
        isDeleted: 0,
        deletedAt: null,
        createdAt: ts,
        updatedAt: ts,
      );

      final domain = TransactionMapper.toDomain(entry);
      expect(domain.amount, 10.0);
      expect(domain.originalCurrencyCode, 'USD');
      expect(domain.convertedCurrencyCode, 'IDR');
      expect(domain.convertedAmount, 160000);
      expect(domain.exchangeRateScaled, 1600000000000);
      expect(domain.effectiveWalletAmount, 160000);

      final roundTrip = TransactionMapper.toCompanion(domain);
      expect(roundTrip.amount.value, 10);
      expect(roundTrip.originalCurrencyCode.value, 'USD');
      expect(roundTrip.convertedCurrencyCode.value, 'IDR');
      expect(roundTrip.convertedAmount.value, 160000);
      expect(roundTrip.exchangeRateScaled.value, 1600000000000);

      // Cross-currency companion without FX metadata must fail fast
      expect(
        () => TransactionMapper.toCompanion(
          TransactionItem(
            id: 'tx_missing_fx',
            description: 'Missing FX',
            amount: 10,
            type: TransactionType.expense,
            categoryId: 'bills',
            walletId: 'w_idr',
            journalId: 'journal_default',
            timestamp: DateTime.utc(2026, 5, 10, 14, 0),
          ),
          originalCurrencyCode: 'USD',
          convertedCurrencyCode: 'IDR',
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('4. Editing description or category never corrupts converted_amount, exchange_rate_scaled, or currency metadata', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      addTearDown(() async => await db.close());

      await repos.wallets.createWallet(const Wallet(
        id: 'w_idr_fx',
        journalId: 'journal_default',
        name: 'Bank IDR',
        type: WalletType.bank,
        balance: 1000000,
        currency: 'IDR',
      ));

      final txUsd = TransactionItem(
        id: 'tx_fx_preserve',
        description: 'SaaS Subscription',
        amount: 10,
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: 'w_idr_fx',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 5, 10, 15, 0),
        originalCurrencyCode: 'USD',
        convertedCurrencyCode: 'IDR',
        convertedAmount: 160000,
        exchangeRateScaled: 1600000000000,
      );
      await repos.transactions.createTransaction(
        txUsd,
        originalCurrencyCode: 'USD',
        convertedCurrencyCode: 'IDR',
        convertedAmount: 160000,
        exchangeRateScaled: 1600000000000,
      );

      // Direct repository edit of description & category
      final loaded = await repos.transactions.getTransactionById('tx_fx_preserve');
      expect(loaded, isNotNull);
      await repos.transactions.updateTransaction(
        loaded!.copyWith(description: 'SaaS Renewed', categoryId: 'shopping'),
      );

      final rawAfterRepo = await (db.select(db.transactionEntries)
            ..where((t) => t.id.equals('tx_fx_preserve')))
          .getSingle();
      expect(rawAfterRepo.description, 'SaaS Renewed');
      expect(rawAfterRepo.categoryId, 'shopping');
      expect(rawAfterRepo.amount, 10);
      expect(rawAfterRepo.convertedAmount, 160000);
      expect(rawAfterRepo.exchangeRateScaled, 1600000000000);
      expect(rawAfterRepo.originalCurrencyCode, 'USD');
      expect(rawAfterRepo.convertedCurrencyCode, 'IDR');
      expect(await repos.transactions.calculateWalletBalance('w_idr_fx'), 840000);

      // Edit via RinariState as well
      final state = RinariState(repositories: repos);
      addTearDown(state.dispose);
      await state.initialize();

      final inState = state.transactions.firstWhere((t) => t.id == 'tx_fx_preserve');
      await state.updateTransaction(inState.copyWith(description: 'SaaS Via State', categoryId: 'bills'));

      final rawAfterState = await (db.select(db.transactionEntries)
            ..where((t) => t.id.equals('tx_fx_preserve')))
          .getSingle();
      expect(rawAfterState.description, 'SaaS Via State');
      expect(rawAfterState.amount, 10);
      expect(rawAfterState.convertedAmount, 160000);
      expect(rawAfterState.exchangeRateScaled, 1600000000000);
      expect(rawAfterState.originalCurrencyCode, 'USD');
      expect(rawAfterState.convertedCurrencyCode, 'IDR');
      expect(state.wallets.firstWhere((w) => w.id == 'w_idr_fx').balance, 840000.0);
    });

    test('5. RAM wallet balance matches SQLite calculateWalletBalance and getCalculatedBalance after add, update, delete, and reload', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      addTearDown(() async => await db.close());

      final reposA = RinariRepositories.fromDatabase(db);
      final stateA = RinariState(repositories: reposA);
      await stateA.initialize();

      await stateA.addWallet(const Wallet(
        id: 'w_sync_idr',
        journalId: 'journal_default',
        name: 'Rekening Sync',
        type: WalletType.bank,
        balance: 1000000,
        currency: 'IDR',
      ));

      Future<void> assertRamMatchesSqlite(RinariState s, RinariRepositories r, int expected) async {
        final ramBal = s.allWalletsGlobal.firstWhere((w) => w.id == 'w_sync_idr').balance.round();
        final sqlTxBal = await r.transactions.calculateWalletBalance('w_sync_idr');
        final sqlWalBal = await r.wallets.getCalculatedBalance('w_sync_idr');
        expect(ramBal, expected);
        expect(sqlTxBal, expected);
        expect(sqlWalBal, expected);
      }

      await assertRamMatchesSqlite(stateA, reposA, 1000000);

      // Add same-currency expense (150,000 IDR) -> 850,000
      final txLocal = TransactionItem(
        id: 'tx_sync_local',
        description: 'Belanja',
        amount: 150000,
        type: TransactionType.expense,
        categoryId: 'shopping',
        walletId: 'w_sync_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 5, 10, 10, 0),
      );
      await stateA.addTransaction(txLocal);
      await assertRamMatchesSqlite(stateA, reposA, 850000);

      // Add cross-currency expense (10 USD -> 160,000 IDR) -> 690,000
      final txFx = TransactionItem(
        id: 'tx_sync_fx',
        description: 'Domain USD',
        amount: 10,
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: 'w_sync_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 5, 10, 11, 0),
        originalCurrencyCode: 'USD',
        convertedCurrencyCode: 'IDR',
        convertedAmount: 160000,
        exchangeRateScaled: 1600000000000,
      );
      await stateA.addTransaction(txFx);
      await assertRamMatchesSqlite(stateA, reposA, 690000);

      // Update same-currency amount (150,000 -> 200,000) -> 640,000
      await stateA.updateTransaction(txLocal.copyWith(amount: 200000));
      await assertRamMatchesSqlite(stateA, reposA, 640000);

      // Delete cross-currency tx -> refunds 160,000 -> 800,000
      await stateA.deleteTransaction('tx_sync_fx');
      await assertRamMatchesSqlite(stateA, reposA, 800000);

      stateA.dispose();

      // Reload into fresh RinariState instance -> RAM & SQLite must still match 800,000
      final reposB = RinariRepositories.fromDatabase(db);
      final stateB = RinariState(repositories: reposB);
      addTearDown(stateB.dispose);
      await stateB.initialize();
      await assertRamMatchesSqlite(stateB, reposB, 800000);
    });

    test('6. Quarantine recovery preserves original wallet currency (MYR) instead of defaulting to IDR', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      addTearDown(() async => await db.close());

      await repos.wallets.createWallet(const Wallet(
        id: 'w_quar_myr',
        journalId: 'journal_default',
        name: 'Maybank MYR',
        type: WalletType.bank,
        balance: 500,
        currency: 'MYR',
      ));

      final now = DateTime.utc(2026, 5, 10, 13, 0);
      await repos.quarantine.insertQuarantine(QuarantinedTransaction(
        id: 'q_myr_1',
        legacyTransactionId: 'leg_myr_1',
        walletId: 'w_quar_myr',
        journalId: 'journal_default',
        categoryId: 'food',
        type: TransactionType.expense,
        amount: 35,
        originalCurrencyCode: 'MYR',
        description: 'Nasi Lemak',
        quarantineReason: 'Legacy migration',
        quarantinedAt: now,
      ));

      await repos.quarantine.recoverQuarantine(
        quarantineId: 'q_myr_1',
        recoveredTx: TransactionItem(
          id: 'tx_rec_myr_1',
          description: 'Nasi Lemak',
          amount: 35,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: 'w_quar_myr',
          journalId: 'journal_default',
          timestamp: now,
        ),
        resolvedBy: 'auditor',
      );

      final recovered = await repos.transactions.getTransactionById('tx_rec_myr_1');
      expect(recovered, isNotNull);
      expect(recovered!.originalCurrencyCode, 'MYR');
      expect(recovered.convertedCurrencyCode, 'MYR');
      expect(recovered.convertedAmount, 35);
      expect(await repos.transactions.calculateWalletBalance('w_quar_myr'), 465);
    });

    testWidgets('7. TransactionDetailSheet only lists same-currency wallets when editing a transaction', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      final repos = RinariRepositories.fromDatabase(db);
      final state = RinariState(repositories: repos);
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      await state.initialize();
      await state.addWallet(const Wallet(
        id: 'w_ui_bca',
        journalId: 'journal_default',
        name: 'BCA IDR',
        type: WalletType.bank,
        balance: 500000,
        currency: 'IDR',
      ));
      await state.addWallet(const Wallet(
        id: 'w_ui_gopay',
        journalId: 'journal_default',
        name: 'GoPay IDR',
        type: WalletType.ewallet,
        balance: 200000,
        currency: 'IDR',
      ));
      await state.addWallet(const Wallet(
        id: 'w_ui_usd',
        journalId: 'journal_default',
        name: 'PayPal USD',
        type: WalletType.ewallet,
        balance: 100,
        currency: 'USD',
      ));

      final tx = TransactionItem(
        id: 'tx_ui_edit_1',
        description: 'Kopi Pagi',
        amount: 25000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_ui_bca',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 5, 10, 8, 0),
      );
      await state.addTransaction(tx);

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: TransactionDetailSheet(item: tx, state: state),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Switch to edit mode
      await tester.tap(find.text('Edit Catatan'));
      await tester.pumpAndSettle();

      // Open the wallet dropdown (currently selected: BCA IDR)
      await tester.tap(find.text('BCA IDR').last);
      await tester.pumpAndSettle();

      // Same-currency wallets appear; USD wallet is excluded
      expect(find.text('GoPay IDR'), findsWidgets);
      expect(find.text('PayPal USD'), findsNothing);
    });
  });

  group('Stage B Batch 2 — M-B-03: Previous Month Expense', () {
    test('8. Calculates previous calendar month accurately across year rollover (Jan -> Dec) using effectiveWallClockDateTime', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      await state.initialize();
      await state.addWallet(const Wallet(
        id: 'w_m_idr',
        journalId: 'journal_default',
        name: 'Kas IDR',
        type: WalletType.cash,
        balance: 5000000,
        currency: 'IDR',
      ));

      // November 2025 (must be ignored when ref = Jan 2026)
      await state.addTransaction(TransactionItem(
        id: 'tx_nov_2025',
        description: 'Nov Expense',
        amount: 999000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_m_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2025, 11, 15, 12, 0),
        timezoneOffsetMinutes: 0,
      ));

      // December 2025 expenses
      await state.addTransaction(TransactionItem(
        id: 'tx_dec_1',
        description: 'Dec Expense 1',
        amount: 200000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_m_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2025, 12, 10, 10, 0),
        timezoneOffsetMinutes: 420,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_dec_2',
        description: 'Dec Expense 2',
        amount: 300000,
        type: TransactionType.expense,
        categoryId: 'shopping',
        walletId: 'w_m_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2025, 12, 25, 12, 0),
        timezoneOffsetMinutes: 420,
      ));

      // UTC is Dec 31 20:00, but wall-clock at +07:00 is Jan 1 2026 03:00 -> belongs to January 2026!
      await state.addTransaction(TransactionItem(
        id: 'tx_jan_wallclock',
        description: 'New Year Morning Coffee',
        amount: 400000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_m_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2025, 12, 31, 20, 0),
        timezoneOffsetMinutes: 420,
      ));

      final janRef = DateTime(2026, 1, 15);
      final prevMap = state.getPreviousMonthExpenseByCurrency(janRef);
      expect(prevMap['IDR'], 500000);
      expect(state.getLastMonthExpense(janRef), 500000.0);
      // Current Jan 2026 is 400,000 vs Dec 2025 500,000 => -20.0%
      expect(state.getExpenseChangePercent(janRef), closeTo(-20.0, 0.001));
    });

    test('9. Excludes NOTE, INCOME, and soft-deleted transactions from previous month expense', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      await state.initialize();
      await state.addWallet(const Wallet(
        id: 'w_filter_idr',
        journalId: 'journal_default',
        name: 'Dompet Utama',
        type: WalletType.cash,
        balance: 2000000,
        currency: 'IDR',
      ));

      final aprilRef = DateTime(2026, 5, 10);
      await state.addTransaction(TransactionItem(
        id: 'tx_apr_active',
        description: 'Aktif April',
        amount: 120000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_filter_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 4, 10, 12, 0),
        timezoneOffsetMinutes: 0,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_apr_deleted',
        description: 'Terhapus April',
        amount: 80000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_filter_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 4, 12, 12, 0),
        timezoneOffsetMinutes: 0,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_apr_income',
        description: 'Gaji April',
        amount: 5000000,
        type: TransactionType.income,
        categoryId: 'salary',
        walletId: 'w_filter_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 4, 15, 12, 0),
        timezoneOffsetMinutes: 0,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_apr_note',
        description: 'Catatan April',
        amount: 0,
        type: TransactionType.note,
        categoryId: 'thought',
        walletId: 'w_filter_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 4, 18, 12, 0),
        timezoneOffsetMinutes: 0,
        isNote: true,
      ));

      await state.deleteTransaction('tx_apr_deleted');

      expect(state.getPreviousMonthExpenseByCurrency(aprilRef)['IDR'], 120000);
      expect(state.getLastMonthExpense(aprilRef), 120000.0);
    });

    test('10. Isolates previous month expense strictly per currency without cross-currency comparison or hardcoded 3450000', () async {
      final db = RinariDatabase(NativeDatabase.memory());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      await state.initialize();
      await state.addWallet(const Wallet(
        id: 'w_iso_idr',
        journalId: 'journal_default',
        name: 'Dompet IDR',
        type: WalletType.cash,
        balance: 1000000,
        currency: 'IDR',
      ));
      await state.addWallet(const Wallet(
        id: 'w_iso_usd',
        journalId: 'journal_default',
        name: 'Dompet USD',
        type: WalletType.bank,
        balance: 500,
        currency: 'USD',
      ));

      // Last month (April 2026): IDR 200,000 and USD 50
      await state.addTransaction(TransactionItem(
        id: 'tx_iso_apr_idr',
        description: 'April IDR',
        amount: 200000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_iso_idr',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 4, 5, 12, 0),
        timezoneOffsetMinutes: 0,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_iso_apr_usd',
        description: 'April USD',
        amount: 50,
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: 'w_iso_usd',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 4, 6, 12, 0),
        timezoneOffsetMinutes: 0,
      ));

      // Current month (May 2026): only USD expense (100 USD), 0 IDR
      await state.addTransaction(TransactionItem(
        id: 'tx_iso_may_usd',
        description: 'May USD',
        amount: 100,
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: 'w_iso_usd',
        journalId: 'journal_default',
        timestamp: DateTime.utc(2026, 5, 6, 12, 0),
        timezoneOffsetMinutes: 0,
      ));

      final mayRef = DateTime(2026, 5, 15);
      final prevMap = state.getPreviousMonthExpenseByCurrency(mayRef);
      expect(prevMap['IDR'], 200000);
      expect(prevMap['USD'], 50);

      // activeJournalCurrency is IDR (default preference when multi-currency)
      // Must compare 0 IDR (May) vs 200,000 IDR (April), NEVER 100 USD vs 200,000 IDR!
      expect(state.getLastMonthExpense(mayRef), 200000.0);
      expect(state.getExpenseChangePercent(mayRef), closeTo(-100.0, 0.001));

      // Single-currency USD journal must also NOT compare against 3,450,000
      await state.createJournal(const JournalContext(
        id: 'j_usd_only',
        name: 'USD Trip',
        description: 'USD',
        icon: Icons.flight,
      ));
      await state.addWallet(const Wallet(
        id: 'w_only_usd',
        journalId: 'j_usd_only',
        name: 'Bank USD',
        type: WalletType.bank,
        balance: 1000,
        currency: 'USD',
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_u_apr',
        description: 'Hotel Apr',
        amount: 100,
        type: TransactionType.expense,
        categoryId: 'cat_j_usd_only_bills',
        walletId: 'w_only_usd',
        journalId: 'j_usd_only',
        timestamp: DateTime.utc(2026, 4, 20, 12, 0),
        timezoneOffsetMinutes: 0,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_u_may',
        description: 'Hotel May',
        amount: 120,
        type: TransactionType.expense,
        categoryId: 'cat_j_usd_only_bills',
        walletId: 'w_only_usd',
        journalId: 'j_usd_only',
        timestamp: DateTime.utc(2026, 5, 20, 12, 0),
        timezoneOffsetMinutes: 0,
      ));

      expect(state.getPreviousMonthExpenseByCurrency(mayRef), {'USD': 100});
      expect(state.getLastMonthExpense(mayRef), 100.0);
      expect(state.getExpenseChangePercent(mayRef), closeTo(20.0, 0.001));
    });

    testWidgets('11. Zero-state without previous month data never displays fake comparison badge in RinariBalanceCard', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      await state.initialize();
      await state.addWallet(const Wallet(
        id: 'w_zero_idr',
        journalId: 'journal_default',
        name: 'Dompet Baru',
        type: WalletType.cash,
        balance: 100000,
        currency: 'IDR',
      ));

      expect(state.lastMonthExpense, 0.0);
      expect(state.expenseChangePercent, 0.0);

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: RinariBalanceCard(
              totalBalance: state.totalBalance,
              isMasked: false,
              onToggleMask: () {},
              monthlyIncome: state.monthlyIncome,
              monthlyExpense: state.monthlyExpense,
              expenseChangePercent: state.expenseChangePercent,
              currency: state.activeJournalCurrency,
              balancesByCurrency: state.balancesByCurrency,
              monthlyIncomeByCurrency: state.monthlyIncomeByCurrency,
              monthlyExpenseByCurrency: state.monthlyExpenseByCurrency,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('dibanding bulan lalu'), findsNothing);
      expect(find.textContaining('3450000'), findsNothing);
    });

    testWidgets('12. RinariBalanceCard renders accurate percentage badge when real previous month data exists', (tester) async {
      final db = RinariDatabase(NativeDatabase.memory());
      final state = RinariState(repositories: RinariRepositories.fromDatabase(db));
      addTearDown(() async {
        await state.disposeAsync();
        await db.close();
      });

      await state.initialize();
      await state.addWallet(const Wallet(
        id: 'w_badge_idr',
        journalId: 'journal_default',
        name: 'Dompet Aktif',
        type: WalletType.cash,
        balance: 1000000,
        currency: 'IDR',
      ));

      final now = DateTime.now();
      final prevMonthYear = now.month == 1 ? now.year - 1 : now.year;
      final prevMonth = now.month == 1 ? 12 : now.month - 1;
      final prevTxTime = DateTime.utc(prevMonthYear, prevMonth, 10, 12, 0);
      final currTxTime = DateTime.utc(now.year, now.month, 10, 12, 0);

      await state.addTransaction(TransactionItem(
        id: 'tx_badge_prev',
        description: 'Bulan Lalu',
        amount: 200000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_badge_idr',
        journalId: 'journal_default',
        timestamp: prevTxTime,
        timezoneOffsetMinutes: 0,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_badge_curr',
        description: 'Bulan Ini',
        amount: 160000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: 'w_badge_idr',
        journalId: 'journal_default',
        timestamp: currTxTime,
        timezoneOffsetMinutes: 0,
      ));

      expect(state.lastMonthExpense, 200000.0);
      expect(state.monthlyExpense, 160000.0);
      expect(state.expenseChangePercent, closeTo(-20.0, 0.001));

      await tester.pumpWidget(
        MaterialApp(
          theme: RinariTheme.lightTheme,
          home: Scaffold(
            body: RinariBalanceCard(
              totalBalance: state.totalBalance,
              isMasked: false,
              onToggleMask: () {},
              monthlyIncome: state.monthlyIncome,
              monthlyExpense: state.monthlyExpense,
              expenseChangePercent: state.expenseChangePercent,
              currency: state.activeJournalCurrency,
              balancesByCurrency: state.balancesByCurrency,
              monthlyIncomeByCurrency: state.monthlyIncomeByCurrency,
              monthlyExpenseByCurrency: state.monthlyExpenseByCurrency,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('20.0% lebih hemat dibanding bulan lalu'), findsOneWidget);
    });
  });
}
