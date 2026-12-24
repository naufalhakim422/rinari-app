import '../../models/category_item.dart';
import '../../models/transaction_item.dart';

abstract class TransactionRepository {
  /// Mengambil daftar transaksi berdasarkan filter konteks jurnal atau dompet
  Future<List<TransactionItem>> getTransactions({
    String? journalId,
    String? walletId,
    bool includeDeleted = false,
  });

  /// Mengambil transaksi spesifik berdasarkan primary key ID
  Future<TransactionItem?> getTransactionById(String id);

  /// Menyisipkan transaksi baru (finansial atau catatan reflektif)
  Future<void> createTransaction(
    TransactionItem item, {
    String? syncStatus,
    String? originalCurrencyCode,
    String? convertedCurrencyCode,
    int? exchangeRateScaled,
    int? convertedAmount,
  });

  /// Memperbarui atribut bisnis transaksi (otomatis mewajibkan sync_status = PENDING melalui trigger)
  Future<void> updateTransaction(
    TransactionItem item, {
    String? syncStatus,
    String? originalCurrencyCode,
    String? convertedCurrencyCode,
    int? exchangeRateScaled,
    int? convertedAmount,
  });

  /// Menghapus transaksi secara logis (soft-delete: is_deleted = 1, deleted_at = now)
  Future<void> softDeleteTransaction(String id);

  /// Memulihkan transaksi yang dihapus secara logis (restore: is_deleted = 0, deleted_at = null)
  Future<void> restoreTransaction(String id);

  /// Membuat pembalikan (reversal) atomik untuk transaksi penyesuaian sistem
  Future<void> createReversal({
    required String targetTransactionId,
    required String reversalTransactionId,
    required DateTime timestamp,
    String? description,
  });

  /// Membuat transaksi penyesuaian sistem (is_system_adjustment = 1)
  Future<void> createSystemAdjustment({
    required String id,
    required String walletId,
    required String journalId,
    required String categoryId,
    required TransactionType type,
    required int amount,
    required String currencyCode,
    required DateTime timestamp,
    required String description,
  });

  /// Menghitung saldo saldo riil dompet (initial_balance + sum(INCOME) - sum(EXPENSE))
  Future<int> calculateWalletBalance(String walletId);

  /// Reactive stream untuk memantau perubahan transaksi secara real-time
  Stream<List<TransactionItem>> watchTransactions({
    String? journalId,
    String? walletId,
    bool includeDeleted = false,
  });
}
