import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/journal_context.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/utils/currency_formatter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RINARI Step 3.5.6.5: Currency Consistency & Display Integrity Suite', () {
    test('1. CurrencyFormatter.getSymbol returns correct symbol for all supported currencies', () {
      expect(CurrencyFormatter.getSymbol('IDR'), 'Rp');
      expect(CurrencyFormatter.getSymbol('MYR'), 'RM');
      expect(CurrencyFormatter.getSymbol('SGD'), 'S\$');
      expect(CurrencyFormatter.getSymbol('JPY'), '¥');
      expect(CurrencyFormatter.getSymbol('SAR'), 'SAR');
      expect(CurrencyFormatter.getSymbol('USD'), '\$');
      expect(CurrencyFormatter.getSymbol('EUR'), '€');
      expect(CurrencyFormatter.getSymbol('IDR (Rp)'), 'Rp');
      expect(CurrencyFormatter.getSymbol('MYR (RM)'), 'RM');
      expect(CurrencyFormatter.getSymbol('UNKNOWN'), 'UNK');
      expect(CurrencyFormatter.getSymbol(null), 'Rp');
    });

    test('2. Currency Source of Truth: Wallets and transactions strictly maintain their own currency', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      // Buat jurnal pengujian
      final journal = const JournalContext(
        id: 'journal_intl',
        name: 'International Journal',
        description: 'Jurnal Internasional',
        icon: Icons.public,
      );
      await state.addJournal(journal);
      state.setActiveJournal(journal.id);

      // Buat kategori terisolasi pada jurnal internasional
      final catFoodIntl = const CategoryItem(
        id: 'cat_food_intl',
        name: 'Makanan Intl',
        type: TransactionType.expense,
        icon: Icons.restaurant,
        journalId: 'journal_intl',
      );
      await state.addCategory(catFoodIntl);

      // Tambahkan dompet dengan mata uang MYR
      final walletMyr = const Wallet(
        id: 'wallet_myr_1',
        journalId: 'journal_intl',
        name: 'Maybank MY',
        type: WalletType.bank,
        balance: 1500,
        currency: 'MYR',
      );
      await state.addWallet(walletMyr);

      // Pastikan dompet menyimpan MYR
      expect(state.getWalletCurrency('wallet_myr_1'), 'MYR');
      expect(state.activeJournalCurrency, 'MYR');

      // Tambah transaksi ke dompet MYR
      final now = DateTime.now();
      final tx = TransactionItem(
        id: 'tx_myr_1',
        journalId: 'journal_intl',
        walletId: 'wallet_myr_1',
        categoryId: 'cat_food_intl',
        description: 'Makan Nasi Lemak',
        amount: 25.0,
        type: TransactionType.expense,
        timestamp: now,
      );
      await state.addTransaction(tx);

      // Verifikasi transaksi terhubung ke mata uang dompet
      expect(state.getWalletCurrency(tx.walletId), 'MYR');
      final formattedAmt = CurrencyFormatter.format(tx.amount, currency: state.getWalletCurrency(tx.walletId));
      expect(formattedAmt.contains('RM'), isTrue);
      expect(formattedAmt.contains('Rp'), isFalse);

      await state.disposeAsync();
    });

    test('3. Global Setting as Default: Changing default currency does NOT alter existing wallets or transactions', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      // Status awal: default currency IDR
      expect(state.currencyCode, 'IDR');
      expect(state.defaultNewWalletCurrency, 'IDR');

      // Buat dompet IDR
      final walletIdr = const Wallet(
        id: 'w_idr_initial',
        journalId: 'journal_default',
        name: 'BCA Utama',
        type: WalletType.bank,
        balance: 5000000,
        currency: 'IDR',
      );
      await state.addWallet(walletIdr);

      final txIdr = TransactionItem(
        id: 'tx_idr_initial',
        journalId: 'journal_default',
        walletId: 'w_idr_initial',
        categoryId: 'bills',
        description: 'Tagihan Listrik',
        amount: 250000,
        type: TransactionType.expense,
        timestamp: DateTime.now(),
      );
      await state.addTransaction(txIdr);

      final balBefore = state.wallets.firstWhere((w) => w.id == 'w_idr_initial').balance;
      expect(balBefore, 4750000.0);

      // Ubah preferensi global ke MYR (RM)
      await state.setCurrency('MYR (RM)');

      // Preferensi default baru berubah
      expect(state.currencyCode, 'MYR');
      expect(state.defaultNewWalletCurrency, 'MYR');

      // DOMPET DAN TRANSAKSI LAMA WAJIB TIDAK BERUBAH SAMA SEKALI
      final walletAfter = state.wallets.firstWhere((w) => w.id == 'w_idr_initial');
      expect(walletAfter.currency, 'IDR');
      expect(walletAfter.balance, 4750000.0);

      final txAfter = state.transactions.firstWhere((t) => t.id == 'tx_idr_initial');
      expect(state.getWalletCurrency(txAfter.walletId), 'IDR');
      expect(txAfter.amount, 250000.0);

      await state.disposeAsync();
    });

    test('4. Home Dashboard Single Currency Display: Formats with native wallet symbol (RM, not Rp)', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      final journal = const JournalContext(
        id: 'journal_kl',
        name: 'Kuala Lumpur Trip',
        description: 'Trip KL',
        icon: Icons.flight,
      );
      await state.addJournal(journal);
      state.setActiveJournal(journal.id);

      // Tambahkan 1 dompet MYR
      final walletMyr = const Wallet(
        id: 'w_myr_kl',
        journalId: 'journal_kl',
        name: 'Cash Ringgit',
        type: WalletType.cash,
        balance: 350,
        currency: 'MYR',
      );
      await state.addWallet(walletMyr);

      // Active journal currency wajib MYR meskipun state.currencyCode bernilai IDR
      expect(state.activeCurrencies, {'MYR'});
      expect(state.activeJournalCurrency, 'MYR');
      expect(state.totalBalance, 350.0);

      // Format saldo harus menggunakan RM, bukan Rp
      final formattedBal = CurrencyFormatter.format(state.totalBalance, currency: state.activeJournalCurrency);
      expect(formattedBal.contains('RM'), isTrue);
      expect(formattedBal.contains('Rp'), isFalse);

      await state.disposeAsync();
    });

    test('5. Multi-Currency Isolation: Home Dashboard NEVER sums across different currencies', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      final journal = const JournalContext(
        id: 'journal_multi',
        name: 'Multi Currency Journal',
        description: 'Multi Currency Test',
        icon: Icons.account_balance,
      );
      await state.addJournal(journal);
      state.setActiveJournal(journal.id);

      final wIdr = const Wallet(
        id: 'w_multi_idr',
        journalId: 'journal_multi',
        name: 'Rupiah Wallet',
        type: WalletType.cash,
        balance: 1000000,
        currency: 'IDR',
      );
      final wMyr = const Wallet(
        id: 'w_multi_myr',
        journalId: 'journal_multi',
        name: 'Ringgit Wallet',
        type: WalletType.cash,
        balance: 200,
        currency: 'MYR',
      );
      final wUsd = const Wallet(
        id: 'w_multi_usd',
        journalId: 'journal_multi',
        name: 'USD Wallet',
        type: WalletType.bank,
        balance: 50,
        currency: 'USD',
      );

      await state.addWallet(wIdr);
      await state.addWallet(wMyr);
      await state.addWallet(wUsd);

      expect(state.isMultiCurrency, isTrue);
      expect(state.activeCurrencies, {'IDR', 'MYR', 'USD'});

      final balances = state.balancesByCurrency;
      expect(balances['IDR'], 1000000);
      expect(balances['MYR'], 200);
      expect(balances['USD'], 50);

      // DILARANG MENJUMLAHKAN IDR + MYR + USD MENJADI SATU ANGKA (Misal: 1000250)
      expect(balances.length, 3);
      expect(balances.values.reduce((a, b) => a + b), 1000250); // Hanya akumulasi internal tes, state tidak pernah menggabungkan

      await state.disposeAsync();
    });

    test('6. Income and Expense Partitioning: Grouped independently per currency', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      final journal = const JournalContext(
        id: 'journal_dual',
        name: 'Dual Journal',
        description: 'Dual Currency Test',
        icon: Icons.payments,
      );
      await state.addJournal(journal);
      state.setActiveJournal(journal.id);

      // Buat kategori untuk journal_dual
      final catSalaryDual = const CategoryItem(
        id: 'cat_salary_dual',
        name: 'Gaji Dual',
        type: TransactionType.income,
        icon: Icons.work,
        journalId: 'journal_dual',
      );
      final catFoodDual = const CategoryItem(
        id: 'cat_food_dual',
        name: 'Makanan Dual',
        type: TransactionType.expense,
        icon: Icons.restaurant,
        journalId: 'journal_dual',
      );
      await state.addCategory(catSalaryDual);
      await state.addCategory(catFoodDual);

      await state.addWallet(const Wallet(
        id: 'w_d_idr',
        journalId: 'journal_dual',
        name: 'IDR W',
        type: WalletType.cash,
        balance: 100000,
        currency: 'IDR',
      ));
      await state.addWallet(const Wallet(
        id: 'w_d_myr',
        journalId: 'journal_dual',
        name: 'MYR W',
        type: WalletType.cash,
        balance: 100,
        currency: 'MYR',
      ));

      final now = DateTime.now();
      // Transaksi IDR: Income 500k, Expense 100k
      await state.addTransaction(TransactionItem(
        id: 'tx_inc_idr',
        journalId: 'journal_dual',
        walletId: 'w_d_idr',
        categoryId: 'cat_salary_dual',
        description: 'Bonus IDR',
        amount: 500000,
        type: TransactionType.income,
        timestamp: now,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_exp_idr',
        journalId: 'journal_dual',
        walletId: 'w_d_idr',
        categoryId: 'cat_food_dual',
        description: 'Makan IDR',
        amount: 100000,
        type: TransactionType.expense,
        timestamp: now,
      ));

      // Transaksi MYR: Income 50, Expense 20
      await state.addTransaction(TransactionItem(
        id: 'tx_inc_myr',
        journalId: 'journal_dual',
        walletId: 'w_d_myr',
        categoryId: 'cat_salary_dual',
        description: 'Freelance MYR',
        amount: 50,
        type: TransactionType.income,
        timestamp: now,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_exp_myr',
        journalId: 'journal_dual',
        walletId: 'w_d_myr',
        categoryId: 'cat_food_dual',
        description: 'Grab MYR',
        amount: 20,
        type: TransactionType.expense,
        timestamp: now,
      ));

      final incByCur = state.monthlyIncomeByCurrency;
      final expByCur = state.monthlyExpenseByCurrency;

      expect(incByCur['IDR'], 500000);
      expect(incByCur['MYR'], 50);
      expect(expByCur['IDR'], 100000);
      expect(expByCur['MYR'], 20);

      await state.disposeAsync();
    });

    test('7. Daily Subtotals in Journal: Grouped accurately per currency without cross-addition', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      final now = DateTime.now();
      final dayKey = DateTime(now.year, now.month, now.day);

      await state.addWallet(const Wallet(
        id: 'w_j_idr',
        journalId: 'journal_default',
        name: 'IDR Cash',
        type: WalletType.cash,
        balance: 50000,
        currency: 'IDR',
      ));
      await state.addWallet(const Wallet(
        id: 'w_j_sgd',
        journalId: 'journal_default',
        name: 'SGD Cash',
        type: WalletType.cash,
        balance: 100,
        currency: 'SGD',
      ));

      await state.addTransaction(TransactionItem(
        id: 'tx_sub_idr',
        journalId: 'journal_default',
        walletId: 'w_j_idr',
        categoryId: 'food',
        description: 'Kopi IDR',
        amount: 20000,
        type: TransactionType.expense,
        timestamp: now,
      ));
      await state.addTransaction(TransactionItem(
        id: 'tx_sub_sgd',
        journalId: 'journal_default',
        walletId: 'w_j_sgd',
        categoryId: 'transport',
        description: 'MRT SGD',
        amount: 5,
        type: TransactionType.expense,
        timestamp: now,
      ));

      final dailySubtotals = state.getDailySubtotalsByCurrency(dayKey);
      expect(dailySubtotals['IDR']?.expense, 20000);
      expect(dailySubtotals['SGD']?.expense, 5);

      await state.disposeAsync();
    });

    test('8. CSV Export Integrity: Includes correct currency code and preserves numerical values', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      await state.addWallet(const Wallet(
        id: 'w_csv_myr',
        journalId: 'journal_default',
        name: 'Maybank Card',
        type: WalletType.bank,
        balance: 500,
        currency: 'MYR',
      ));

      await state.addTransaction(TransactionItem(
        id: 'tx_csv_1',
        journalId: 'journal_default',
        walletId: 'w_csv_myr',
        categoryId: 'food',
        description: 'Makan Siang Penang',
        amount: 15,
        type: TransactionType.expense,
        timestamp: DateTime(2026, 11, 25, 12, 30),
      ));

      final csv = state.exportTransactionsAsCsv(activeJournalOnly: true);
      expect(csv.contains('MataUang'), isTrue);
      expect(csv.contains('MYR'), isTrue);
      expect(csv.contains('15'), isTrue);
      expect(csv.contains('Makan Siang Penang'), isTrue);

      await state.disposeAsync();
    });

    test('9. Journal Switching isolates currency metrics completely', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      // Jurnal A: Hanya IDR
      final jA = const JournalContext(id: 'j_idr', name: 'Domestik', description: 'Domestik', icon: Icons.home);
      await state.addJournal(jA);
      await state.addWallet(const Wallet(id: 'w_a', journalId: 'j_idr', name: 'BCA', type: WalletType.bank, balance: 100000, currency: 'IDR'));

      // Jurnal B: Hanya JPY
      final jB = const JournalContext(id: 'j_jpy', name: 'Liburan Jepang', description: 'Jepang', icon: Icons.map);
      await state.addJournal(jB);
      await state.addWallet(const Wallet(id: 'w_b', journalId: 'j_jpy', name: 'Suica', type: WalletType.ewallet, balance: 5000, currency: 'JPY'));

      // Di Jurnal A:
      state.setActiveJournal('j_idr');
      expect(state.activeCurrencies, {'IDR'});
      expect(state.activeJournalCurrency, 'IDR');
      expect(state.totalBalance, 100000.0);

      // Pindah ke Jurnal B:
      state.setActiveJournal('j_jpy');
      expect(state.activeCurrencies, {'JPY'});
      expect(state.activeJournalCurrency, 'JPY');
      expect(state.totalBalance, 5000.0);

      await state.disposeAsync();
    });

    test('10. Reconciled companion wallets preserve the base wallet currency', () async {
      final state = RinariState(databaseExecutor: NativeDatabase.memory());
      await state.initialize();

      final j1 = const JournalContext(id: 'j_rec_1', name: 'Journal 1', description: 'J1', icon: Icons.folder);
      final j2 = const JournalContext(id: 'j_rec_2', name: 'Journal 2', description: 'J2', icon: Icons.folder);
      await state.addJournal(j1);
      await state.addJournal(j2);

      // Dompet ambigu dalam mata uang SGD
      final ambiguousWallet = const Wallet(
        id: 'w_ambiguous_sgd',
        journalId: 'j_rec_1',
        name: 'DBS SGD',
        type: WalletType.bank,
        balance: 1000,
        currency: 'SGD',
        reconciliationStatus: 'PENDING_USER_RESOLUTION',
      );
      await state.addWallet(ambiguousWallet);

      // Rekonsiliasi: 600 ke j_rec_1, 400 ke j_rec_2
      await state.reconcileWallet(
        walletId: 'w_ambiguous_sgd',
        initialBalanceByJournal: {
          'j_rec_1': 600,
          'j_rec_2': 400,
        },
      );

      final wBase = state.allWalletsGlobal.firstWhere((w) => w.id == 'w_ambiguous_sgd');
      expect(wBase.currency, 'SGD');
      expect(wBase.balance, 600.0);
      expect(wBase.reconciliationStatus, 'RESOLVED');

      final wCompanion = state.allWalletsGlobal.firstWhere((w) => w.id == 'w_ambiguous_sgd_j_rec_2');
      expect(wCompanion.currency, 'SGD');
      expect(wCompanion.balance, 400.0);
      expect(wCompanion.reconciliationStatus, 'RESOLVED');

      await state.disposeAsync();
    });
  });
}
