import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/models/wallet.dart';
import 'package:rinari_app/core/state/rinari_state.dart';
import 'package:rinari_app/core/utils/currency_formatter.dart';

void main() {
  group('RINARI Step 3.5.5 Multi-Currency Financial Integrity Tests', () {
    late RinariState state;
    late Wallet walletIdr;
    late Wallet walletSgd;

    setUp(() async {
      state = RinariState();

      // Clear existing active transactions to establish clean test state
      while (state.transactions.isNotEmpty) {
        await state.deleteTransaction(state.transactions.first.id);
      }

      // Clear existing active wallets by archiving them to establish isolated test state
      for (final w in List<Wallet>.from(state.activeWallets)) {
        await state.archiveWallet(w.id);
      }

      // Create test wallets in two distinct currencies
      walletIdr = const Wallet(
        id: 'test_w_idr',
        name: 'Dompet IDR Tunai',
        type: WalletType.cash,
        balance: 500000,
        currency: 'IDR',
      );

      walletSgd = const Wallet(
        id: 'test_w_sgd',
        name: 'DBS Bank SGD',
        type: WalletType.bank,
        balance: 100,
        currency: 'SGD',
      );

      await state.addWallet(walletIdr);
      await state.addWallet(walletSgd);
    });

    test('1. Saldo IDR dan SGD tidak pernah dijumlahkan (Zero-Conversion Invariant)', () {
      expect(state.isMultiCurrency, isTrue);
      expect(state.activeCurrencies, containsAll(['IDR', 'SGD']));

      final balances = state.balancesByCurrency;
      expect(balances['IDR'], 500000);
      expect(balances['SGD'], 100);

      // Financial integrity invariant: totalBalance must NEVER equal raw sum (500100)
      expect(state.totalBalance, isNot(500100.0));
      // In multi-currency, totalBalance returns the selected display currency balance without cross-summation
      expect(state.totalBalance, 500000.0);
    });

    test('2. Pemasukan dan pengeluaran bulanan terpisah berdasarkan currency', () {
      final now = DateTime.now();

      // Income in IDR
      state.addTransaction(TransactionItem(
        id: 'tx_inc_idr',
        description: 'Gaji Bulanan IDR',
        amount: 5000000,
        type: TransactionType.income,
        categoryId: 'salary',
        walletId: walletIdr.id,
        journalId: state.activeJournalId,
        timestamp: now,
      ));

      // Income in SGD
      state.addTransaction(TransactionItem(
        id: 'tx_inc_sgd',
        description: 'Dividen Saham SGD',
        amount: 250,
        type: TransactionType.income,
        categoryId: 'salary',
        walletId: walletSgd.id,
        journalId: state.activeJournalId,
        timestamp: now,
      ));

      // Expense in IDR
      state.addTransaction(TransactionItem(
        id: 'tx_exp_idr',
        description: 'Belanja Bulanan IDR',
        amount: 750000,
        type: TransactionType.expense,
        categoryId: 'shopping',
        walletId: walletIdr.id,
        journalId: state.activeJournalId,
        timestamp: now,
      ));

      // Expense in SGD
      state.addTransaction(TransactionItem(
        id: 'tx_exp_sgd',
        description: 'Langganan SaaS SGD',
        amount: 35,
        type: TransactionType.expense,
        categoryId: 'bills',
        walletId: walletSgd.id,
        journalId: state.activeJournalId,
        timestamp: now,
      ));

      final incomes = state.monthlyIncomeByCurrency;
      final expenses = state.monthlyExpenseByCurrency;

      // Incomes separated by currency
      expect(incomes['IDR'], 5000000);
      expect(incomes['SGD'], 250);
      expect(incomes.values.fold(0, (a, b) => a + b), isNot(state.monthlyIncome.round()));

      // Expenses separated by currency
      expect(expenses['IDR'], 750000);
      expect(expenses['SGD'], 35);
      expect(expenses.values.fold(0, (a, b) => a + b), isNot(state.monthlyExpense.round()));
    });

    test('3. Subtotal harian terpisah berdasarkan currency', () {
      final today = DateTime.now();

      state.addTransaction(TransactionItem(
        id: 'tx_daily_idr',
        description: 'Makan Siang IDR',
        amount: 45000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: walletIdr.id,
        journalId: state.activeJournalId,
        timestamp: today,
      ));

      state.addTransaction(TransactionItem(
        id: 'tx_daily_sgd',
        description: 'Kopi Marina SGD',
        amount: 8,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: walletSgd.id,
        journalId: state.activeJournalId,
        timestamp: today,
      ));

      final daily = state.getDailySubtotalsByCurrency(today);

      expect(daily['IDR']?.expense, 45000);
      expect(daily['SGD']?.expense, 8);

      final idrSubtotal = state.getDailySubtotal(today, 'IDR');
      expect(idrSubtotal.expense, 45000.0);

      final sgdSubtotal = state.getDailySubtotal(today, 'SGD');
      expect(sgdSubtotal.expense, 8.0);
    });

    test('4. Pengeluaran kategori terpisah berdasarkan currency', () {
      final now = DateTime.now();

      // Food in IDR
      state.addTransaction(TransactionItem(
        id: 'tx_food_idr',
        description: 'Restoran IDR',
        amount: 150000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: walletIdr.id,
        journalId: state.activeJournalId,
        timestamp: now,
      ));

      // Food in SGD
      state.addTransaction(TransactionItem(
        id: 'tx_food_sgd',
        description: 'Hawker SGD',
        amount: 12,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: walletSgd.id,
        journalId: state.activeJournalId,
        timestamp: now,
      ));

      final catByCur = state.categoryExpensesByCurrency;
      expect(catByCur['IDR']?['food'], 150000);
      expect(catByCur['SGD']?['food'], 12);

      final idrFood = state.getCategoryExpenses('IDR');
      expect(idrFood['food'], 150000.0);

      final sgdFood = state.getCategoryExpenses('SGD');
      expect(sgdFood['food'], 12.0);
    });

    test('5. NOTE tidak memengaruhi saldo apa pun', () {
      final initialIdrBal = state.balancesByCurrency['IDR'];
      final initialSgdBal = state.balancesByCurrency['SGD'];

      final note = TransactionItem(
        id: 'tx_note_1',
        description: 'Pengingat menabung bulan depan',
        amount: 0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        walletId: walletIdr.id,
        journalId: state.activeJournalId,
        timestamp: DateTime.now(),
        isNote: true,
      );

      state.addTransaction(note);

      expect(state.balancesByCurrency['IDR'], initialIdrBal);
      expect(state.balancesByCurrency['SGD'], initialSgdBal);
      expect(state.monthlyIncomeByCurrency['IDR'] ?? 0, 0);
      expect(state.monthlyExpenseByCurrency['IDR'] ?? 0, 0);
    });

    test('6. Transaksi soft-deleted tidak masuk agregasi dan saldo dikembalikan', () {
      final now = DateTime.now();

      final tx = TransactionItem(
        id: 'tx_del_test',
        description: 'Transaksi Batal IDR',
        amount: 50000,
        type: TransactionType.expense,
        categoryId: 'shopping',
        walletId: walletIdr.id,
        journalId: state.activeJournalId,
        timestamp: now,
      );

      state.addTransaction(tx);
      expect(state.balancesByCurrency['IDR'], 450000);
      expect(state.monthlyExpenseByCurrency['IDR'], 50000);

      state.deleteTransaction('tx_del_test');
      expect(state.balancesByCurrency['IDR'], 500000);
      expect(state.monthlyExpenseByCurrency['IDR'] ?? 0, 0);
    });

    test('7. Wallet archived tidak masuk saldo aktif', () async {
      expect(state.balancesByCurrency.containsKey('SGD'), isTrue);
      expect(state.isMultiCurrency, isTrue);

      await state.archiveWallet(walletSgd.id);

      expect(state.balancesByCurrency.containsKey('SGD'), isFalse);
      expect(state.isMultiCurrency, isFalse);
      expect(state.balancesByCurrency['IDR'], 500000);
    });

    test('8. Hasil perhitungan tetap integer dan akurat tanpa precision drift', () {
      final now = DateTime.now();

      // Add 10 transactions of 100 IDR
      for (int i = 0; i < 10; i++) {
        state.addTransaction(TransactionItem(
          id: 'tx_prec_$i',
          description: 'Mikro Transaksi $i',
          amount: 100,
          type: TransactionType.expense,
          categoryId: 'food',
          walletId: walletIdr.id,
          journalId: state.activeJournalId,
          timestamp: now,
        ));
      }

      expect(state.balancesByCurrency['IDR'], 499000);
      expect(state.monthlyExpenseByCurrency['IDR'], 1000);
      expect(state.balancesByCurrency['IDR'] is int, isTrue);
    });

    test('9. CurrencyFormatter menangani 7 mata uang dengan format presisi yang benar', () {
      // IDR (0 desimal)
      expect(CurrencyFormatter.format(150000, currency: 'IDR'), contains('150.000'));
      expect(CurrencyFormatter.format(150000, currency: 'IDR'), startsWith('Rp'));

      // JPY (0 desimal)
      final jpyFormatted = CurrencyFormatter.format(1500, currency: 'JPY');
      expect(jpyFormatted, contains('1,500'));
      expect(jpyFormatted, startsWith('¥'));
      expect(jpyFormatted, isNot(contains('.'))); // No decimals for JPY

      // SGD (2 desimal)
      final sgdFormatted = CurrencyFormatter.format(150.50, currency: 'SGD');
      expect(sgdFormatted, contains('150.50'));

      // MYR (2 desimal)
      final myrFormatted = CurrencyFormatter.format(250.75, currency: 'MYR');
      expect(myrFormatted, contains('250.75'));
      expect(myrFormatted, contains('RM'));

      // SAR (unit bulat tanpa presisi desimal palsu .00)
      final sarFormatted = CurrencyFormatter.format(300.00, currency: 'SAR');
      expect(sarFormatted, contains('300'));
      expect(sarFormatted, isNot(contains('.00')));
      expect(sarFormatted, contains('SAR'));

      // Foreign currency does NOT fallback to IDR (Rp)
      final gbpFormatted = CurrencyFormatter.format(50, currency: 'GBP');
      expect(gbpFormatted, isNot(startsWith('Rp')));
      expect(gbpFormatted, contains('GBP'));
    });
  });
}
