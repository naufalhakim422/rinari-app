import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:rinari_app/core/database/rinari_database.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/journal_context.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/repositories/implementations/drift_transaction_repository.dart';
import 'package:rinari_app/core/repositories/implementations/drift_wallet_repository.dart';
import 'package:rinari_app/core/repositories/mappers/transaction_mapper.dart';
import 'package:rinari_app/core/repositories/mappers/wallet_mapper.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/utils/currency_formatter.dart';
import 'package:rinari_app/core/utils/monetary_input_validator.dart';
import 'package:rinari_app/core/parser/quick_capture_parser.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Stage 3.5.6.5.2 — Monetary Input Safety & Display Integrity Tests', () {
    late RinariDatabase db;
    late DriftWalletRepository walletRepo;
    late DriftTransactionRepository txRepo;

    setUp(() async {
      db = RinariDatabase(NativeDatabase.memory());
      walletRepo = DriftWalletRepository(db);
      txRepo = DriftTransactionRepository(db);
    });

    tearDown(() async {
      await db.close();
    });

    // ------------------------------------------------------------------------
    // 1. ADD WALLET OPENING BALANCE VALIDATION
    // ------------------------------------------------------------------------
    test('1. Add Wallet rejects fractional non-zero opening balances for all currencies', () {
      final resSgd = MonetaryInputValidator.parseAndValidate(rawText: '150.50', currencyCode: 'SGD');
      expect(resSgd.isValid, isFalse);
      expect(resSgd.hasUnsupportedFraction, isTrue);
      expect(resSgd.errorMessage, contains('Nominal pecahan sen (.50) belum didukung'));

      final resMyr = MonetaryInputValidator.parseAndValidate(rawText: '250.75', currencyCode: 'MYR');
      expect(resMyr.isValid, isFalse);
      expect(resMyr.hasUnsupportedFraction, isTrue);
      expect(resMyr.errorMessage, contains('Nominal pecahan sen (.75) belum didukung'));

      final resUsd = MonetaryInputValidator.parseAndValidate(rawText: '19.99', currencyCode: 'USD');
      expect(resUsd.isValid, isFalse);
      expect(resUsd.hasUnsupportedFraction, isTrue);

      final resComma = MonetaryInputValidator.parseAndValidate(rawText: '250,75', currencyCode: 'EUR');
      expect(resComma.isValid, isFalse);
      expect(resComma.hasUnsupportedFraction, isTrue);
    });

    test('2. Add Wallet accepts whole units and zero decimals (e.g. 150 SGD and 150.00 SGD)', () {
      final resWhole = MonetaryInputValidator.parseAndValidate(rawText: '150', currencyCode: 'SGD');
      expect(resWhole.isValid, isTrue);
      expect(resWhole.amount, 150.0);

      final resDotZero = MonetaryInputValidator.parseAndValidate(rawText: '150.00', currencyCode: 'SGD');
      expect(resDotZero.isValid, isTrue);
      expect(resDotZero.amount, 150.0);

      final resCommaZero = MonetaryInputValidator.parseAndValidate(rawText: '150,00', currencyCode: 'SGD');
      expect(resCommaZero.isValid, isTrue);
      expect(resCommaZero.amount, 150.0);

      final resThousands = MonetaryInputValidator.parseAndValidate(rawText: '150,000', currencyCode: 'IDR');
      expect(resThousands.isValid, isTrue);
      expect(resThousands.amount, 150000.0);
    });

    // ------------------------------------------------------------------------
    // 2. TRANSACTION DETAIL EDIT MODE VALIDATION
    // ------------------------------------------------------------------------
    test('3. Edit Transaction rejects fractional non-zero amounts and accepts whole units', () {
      final resReject = MonetaryInputValidator.parseAndValidate(rawText: '19.99', currencyCode: 'USD');
      expect(resReject.isValid, isFalse);
      expect(resReject.hasUnsupportedFraction, isTrue);

      final resAccept = MonetaryInputValidator.parseAndValidate(rawText: '20', currencyCode: 'USD');
      expect(resAccept.isValid, isTrue);
      expect(resAccept.amount, 20.0);

      final resAcceptZeroDec = MonetaryInputValidator.parseAndValidate(rawText: '20.00', currencyCode: 'USD');
      expect(resAcceptZeroDec.isValid, isTrue);
      expect(resAcceptZeroDec.amount, 20.0);
    });

    // ------------------------------------------------------------------------
    // 3. STORAGE BOUNDARY SAFETY (MAPPERS & REPOSITORIES)
    // ------------------------------------------------------------------------
    test('4. TransactionMapper and WalletMapper throw ArgumentError on fractional inputs', () {
      final fracTx = TransactionItem(
        id: 'tx_frac',
        journalId: 'journal_default',
        walletId: 'w_1',
        categoryId: 'food',
        description: 'Frac Tx',
        amount: 19.99,
        type: TransactionType.expense,
        timestamp: DateTime(2026, 11, 25, 12, 0),
      );

      expect(
        () => TransactionMapper.toCompanion(fracTx),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('FRACTIONAL_AMOUNT_NOT_SUPPORTED'),
        )),
      );

      final fracWallet = const Wallet(
        id: 'w_frac',
        journalId: 'journal_default',
        name: 'Frac Wallet',
        type: WalletType.cash,
        balance: 150.50,
        currency: 'SGD',
      );

      expect(
        () => WalletMapper.toCompanion(fracWallet),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('FRACTIONAL_BALANCE_NOT_SUPPORTED'),
        )),
      );
    });

    test('5. DriftTransactionRepository and RinariState block fractional mutation at boundaries', () async {
      final fracTx = TransactionItem(
        id: 'tx_frac_repo',
        journalId: 'journal_default',
        walletId: 'w_1',
        categoryId: 'food',
        description: 'Frac Tx Repo',
        amount: 15.5,
        type: TransactionType.expense,
        timestamp: DateTime(2026, 11, 25, 12, 0),
      );

      expect(
        () => txRepo.createTransaction(fracTx),
        throwsA(isA<ArgumentError>()),
      );

      expect(
        () => txRepo.updateTransaction(fracTx),
        throwsA(isA<ArgumentError>()),
      );

      final fracWallet = const Wallet(
        id: 'w_frac_state',
        journalId: 'journal_default',
        name: 'Frac State',
        type: WalletType.cash,
        balance: 250.75,
        currency: 'MYR',
      );

      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      expect(() => state.addWallet(fracWallet), throwsA(isA<ArgumentError>()));
      expect(() => state.addTransaction(fracTx), throwsA(isA<ArgumentError>()));
      expect(() => state.updateTransaction(fracTx), throwsA(isA<ArgumentError>()));

      await state.disposeAsync();
    });

    // ------------------------------------------------------------------------
    // 4. GENUINE DRIFT SQLITE PERSISTENCE ROUND-TRIP
    // ------------------------------------------------------------------------
    test('6. Genuine Drift SQLite Round-Trip preserves whole-unit integers exactly', () async {
      final wallet = const Wallet(
        id: 'w_real_sgd',
        journalId: 'journal_default',
        name: 'DBS Bank SGD',
        type: WalletType.bank,
        balance: 150.0,
        currency: 'SGD',
      );

      await walletRepo.createWallet(wallet);

      final fetchedWallet = await walletRepo.getWalletById('w_real_sgd');
      expect(fetchedWallet, isNotNull);
      expect(fetchedWallet!.balance, 150.0);
      expect(fetchedWallet.currency, 'SGD');

      final tx = TransactionItem(
        id: 'tx_real_1',
        journalId: 'journal_default',
        walletId: 'w_real_sgd',
        categoryId: 'food',
        description: 'Dinner SGD',
        amount: 20.0,
        type: TransactionType.expense,
        timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200000, isUtc: true),
      );

      await txRepo.createTransaction(
        tx,
        originalCurrencyCode: 'SGD',
        convertedCurrencyCode: 'SGD',
        convertedAmount: 20,
      );

      final fetchedTxs = await txRepo.getTransactions(walletId: 'w_real_sgd');
      expect(fetchedTxs.length, 1);
      expect(fetchedTxs.first.amount, 20.0);

      // Verify Drift balance calculation via SQL: 150 - 20 = 130
      final updatedWallets = await walletRepo.getWalletsByJournal('journal_default');
      final updatedWallet = updatedWallets.firstWhere((w) => w.id == 'w_real_sgd');
      expect(updatedWallet.balance, 130.0);

      // Update transaction to 25 SGD
      final updatedTx = tx.copyWith(amount: 25.0);
      await txRepo.updateTransaction(updatedTx);

      final updatedTxs = await txRepo.getTransactions(walletId: 'w_real_sgd');
      expect(updatedTxs.first.amount, 25.0);

      final finalWallets = await walletRepo.getWalletsByJournal('journal_default');
      final finalWallet = finalWallets.firstWhere((w) => w.id == 'w_real_sgd');
      expect(finalWallet.balance, 125.0); // 150 - 25 = 125
    });

    // ------------------------------------------------------------------------
    // 5. CURRENCY DISPLAY INTEGRITY (NO FAKE .00 PRECISION)
    // ------------------------------------------------------------------------
    test('7. CurrencyFormatter does NOT display fake .00 or .000 precision for whole numbers', () {
      // Whole numbers in all currencies: decimalDigits must be 0
      final myr = CurrencyFormatter.format(150, currency: 'MYR');
      expect(myr, 'RM 150');
      expect(myr, isNot(contains('.00')));

      final sgd = CurrencyFormatter.format(250, currency: 'SGD');
      expect(sgd, contains('250'));
      expect(sgd, isNot(contains('.00')));

      final usd = CurrencyFormatter.format(20, currency: 'USD');
      expect(usd, '\$ 20');
      expect(usd, isNot(contains('.00')));

      final sar = CurrencyFormatter.format(10, currency: 'SAR');
      expect(sar, 'SAR 10');
      expect(sar, isNot(contains('.00')));

      final idr = CurrencyFormatter.format(150000, currency: 'IDR');
      expect(idr, 'Rp 150.000');
      expect(idr, isNot(contains(',00')));

      final jpy = CurrencyFormatter.format(1500, currency: 'JPY');
      expect(jpy, '¥ 1,500');
      expect(jpy, isNot(contains('.')));

      // If amount has non-zero fraction, preserve without additional rounding
      final sgdFrac = CurrencyFormatter.format(150.50, currency: 'SGD');
      expect(sgdFrac, contains('150.50'));

      final myrFrac = CurrencyFormatter.format(250.75, currency: 'MYR');
      expect(myrFrac, contains('250.75'));
    });

    // ------------------------------------------------------------------------
    // 6. CSV EXPORT & MANUAL ENTRY / QUICK CAPTURE REGRESSION
    // ------------------------------------------------------------------------
    test('8. CSV Export exports genuine stored whole-unit integer values', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      await state.addWallet(const Wallet(
        id: 'w_csv_usd',
        journalId: 'journal_default',
        name: 'Chase USD',
        type: WalletType.bank,
        balance: 100,
        currency: 'USD',
      ));

      await state.addTransaction(TransactionItem(
        id: 'tx_csv_usd_1',
        journalId: 'journal_default',
        walletId: 'w_csv_usd',
        categoryId: 'food',
        description: 'Coffee NYC',
        amount: 20,
        type: TransactionType.expense,
        timestamp: DateTime(2026, 11, 25, 10, 0),
      ));

      final csv = state.exportTransactionsAsCsv(activeJournalOnly: true);
      expect(csv, contains('USD'));
      expect(csv, contains('20'));
      expect(csv, isNot(contains('20.00')));
      expect(csv, contains('Coffee NYC'));

      await state.disposeAsync();
    });

    test('9. QuickCaptureParser and MonetaryInputValidator reject fractions consistently', () {
      final parsed = QuickCaptureParser.parse('Beli kopi 150.50 SGD');
      expect(parsed.isNotEmpty, isTrue);
      expect(parsed.first.hasUnsupportedFraction, isTrue);

      final val = MonetaryInputValidator.parseAndValidate(
        rawText: '150.50',
        currencyCode: 'SGD',
      );
      expect(val.isValid, isFalse);
      expect(val.hasUnsupportedFraction, isTrue);
    });

    test('10. Multi-journal isolation and reconciliation safety remain intact', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      final businessJournal = const JournalContext(
        id: 'j_biz',
        name: 'Business',
        description: 'Business Journal',
        icon: Icons.business,
      );
      await state.addJournal(businessJournal);

      final wPersonal = const Wallet(
        id: 'w_p_idr',
        journalId: 'journal_default',
        name: 'Personal Cash',
        type: WalletType.cash,
        balance: 100000,
        currency: 'IDR',
      );
      final wBusiness = const Wallet(
        id: 'w_b_usd',
        journalId: 'j_biz',
        name: 'Business USD',
        type: WalletType.bank,
        balance: 500,
        currency: 'USD',
      );

      await state.addWallet(wPersonal);
      await state.addWallet(wBusiness);

      // Verify personal journal only sees personal wallet
      state.setActiveJournal('journal_default');
      expect(state.activeWallets.length, 1);
      expect(state.activeWallets.first.id, 'w_p_idr');
      expect(state.totalBalance, 100000.0);

      // Switch to business journal
      state.setActiveJournal('j_biz');
      expect(state.activeWallets.length, 1);
      expect(state.activeWallets.first.id, 'w_b_usd');
      expect(state.totalBalance, 500.0);

      await state.disposeAsync();
    });
  });
}
