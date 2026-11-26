import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/core/models/category_item.dart';
import 'package:rinari_app/core/models/transaction_item.dart';
import 'package:rinari_app/core/state/rinari_state.dart';

void main() {
  group('RinariState Deterministic Tests', () {
    test('Initial balance & transactions consistency', () {
      final state = RinariState();

      // Total balance must equal sum of active wallets
      final expectedBalance = state.activeWallets.fold(0.0, (s, w) => s + w.balance);
      expect(state.totalBalance, expectedBalance);
      expect(state.totalBalance > 0, true);
    });

    test('Adding an expense deducts wallet balance and adds to list', () {
      final state = RinariState();
      final initialBalance = state.totalBalance;
      final targetWallet = state.activeWallets.first;
      final initialWalletBal = targetWallet.balance;

      // Ensure test transaction has a timestamp strictly later than any existing transaction
      final latestExistingTime = state.transactions.isEmpty
          ? DateTime.now()
          : state.transactions
              .map((t) => t.timestamp)
              .reduce((a, b) => a.isAfter(b) ? a : b);
      final testTimestamp = latestExistingTime.add(const Duration(seconds: 1));

      final newExpense = TransactionItem(
        id: 'test_exp_1',
        description: 'Beli Kopi Test',
        amount: 25000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: targetWallet.id,
        journalId: state.activeJournalId,
        timestamp: testTimestamp,
      );

      state.addTransaction(newExpense);

      expect(state.totalBalance, initialBalance - 25000);
      final updatedWallet = state.wallets.firstWhere((w) => w.id == targetWallet.id);
      expect(updatedWallet.balance, initialWalletBal - 25000);
      expect(state.recentTransactions.first.id, 'test_exp_1');
    });

    test('Deleting an expense restores wallet balance and removes from list', () {
      final state = RinariState();
      final targetWallet = state.activeWallets.first;

      final newExpense = TransactionItem(
        id: 'test_del_1',
        description: 'Makan Bakso',
        amount: 30000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: targetWallet.id,
        journalId: state.activeJournalId,
        timestamp: DateTime.now(),
      );

      state.addTransaction(newExpense);
      final balanceAfterAdd = state.totalBalance;

      state.deleteTransaction('test_del_1');
      expect(state.totalBalance, balanceAfterAdd + 30000);
    });

    test('Financial Note addition does NOT alter financial balance', () {
      final state = RinariState();
      final initialBalance = state.totalBalance;

      // Ensure test note has a timestamp strictly later than any existing transaction
      final latestExistingTime = state.transactions.isEmpty
          ? DateTime.now()
          : state.transactions
              .map((t) => t.timestamp)
              .reduce((a, b) => a.isAfter(b) ? a : b);
      final noteTimestamp = latestExistingTime.add(const Duration(seconds: 1));

      final note = TransactionItem(
        id: 'note_1',
        description: 'Niat berhemat minggu ini',
        amount: 0,
        type: TransactionType.note,
        categoryId: 'other_expense',
        walletId: state.defaultWalletId,
        journalId: state.activeJournalId,
        timestamp: noteTimestamp,
        isNote: true,
      );

      state.addTransaction(note);
      expect(state.totalBalance, initialBalance);
      expect(state.recentTransactions.first.id, 'note_1');
      expect(state.recentTransactions.first.isNote, true);
    });

    test('Editing expense amount (50k -> 75k) correctly adjusts wallet without double counting', () {
      final state = RinariState();
      final initialBalance = state.totalBalance;
      final targetWallet = state.activeWallets.first;

      final item = TransactionItem(
        id: 'tx_edit_amt',
        description: 'Makan Siang',
        amount: 50000,
        type: TransactionType.expense,
        categoryId: 'food',
        walletId: targetWallet.id,
        journalId: state.activeJournalId,
        timestamp: DateTime.now(),
      );

      state.addTransaction(item);
      expect(state.totalBalance, initialBalance - 50000);

      // Edit amount to 75000
      final updated = item.copyWith(amount: 75000);
      state.updateTransaction(updated);

      expect(state.totalBalance, initialBalance - 75000);
    });

    test('Moving transaction to a different wallet refunds old and deducts new', () {
      final state = RinariState();
      final walletA = state.activeWallets[0];
      final walletB = state.activeWallets[1];
      final balA_before = walletA.balance;
      final balB_before = walletB.balance;

      final item = TransactionItem(
        id: 'tx_move_wallet',
        description: 'Beli Buku',
        amount: 100000,
        type: TransactionType.expense,
        categoryId: 'education',
        walletId: walletA.id,
        journalId: state.activeJournalId,
        timestamp: DateTime.now(),
      );

      state.addTransaction(item);
      expect(state.wallets.firstWhere((w) => w.id == walletA.id).balance, balA_before - 100000);

      // Move to wallet B
      final updated = item.copyWith(walletId: walletB.id);
      state.updateTransaction(updated);

      expect(state.wallets.firstWhere((w) => w.id == walletA.id).balance, balA_before);
      expect(state.wallets.firstWhere((w) => w.id == walletB.id).balance, balB_before - 100000);
    });

    test('Flipping transaction type from Expense to Income reverses debit and credits wallet', () {
      final state = RinariState();
      final initialBalance = state.totalBalance;
      final targetWallet = state.activeWallets.first;

      final item = TransactionItem(
        id: 'tx_flip_type',
        description: 'Koreksi Transaksi',
        amount: 50000,
        type: TransactionType.expense,
        categoryId: 'other_expense',
        walletId: targetWallet.id,
        journalId: state.activeJournalId,
        timestamp: DateTime.now(),
      );

      state.addTransaction(item);
      expect(state.totalBalance, initialBalance - 50000);

      // Flip to Income
      final updated = item.copyWith(type: TransactionType.income, categoryId: 'salary');
      state.updateTransaction(updated);

      expect(state.totalBalance, initialBalance + 50000);
    });

    test('Mask balance toggle toggles boolean state', () {
      final state = RinariState();
      expect(state.isBalanceMasked, false);
      state.toggleBalanceMask();
      expect(state.isBalanceMasked, true);
      state.toggleBalanceMask();
      expect(state.isBalanceMasked, false);
    });
  });
}
