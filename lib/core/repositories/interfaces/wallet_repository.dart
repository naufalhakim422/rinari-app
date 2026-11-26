import '../../models/wallet.dart';

abstract class WalletRepository {
  /// Mengambil semua dompet dengan opsi menyertakan dompet yang diarsipkan dan filter jurnal
  Future<List<Wallet>> getAllWallets({bool includeArchived = false, String? journalId});

  /// Mengambil dompet milik jurnal tertentu
  Future<List<Wallet>> getWalletsByJournal(String journalId, {bool includeArchived = false});

  /// Mengambil dompet berdasarkan ID dengan saldo terkalkulasi
  Future<Wallet?> getWalletById(String id);

  /// Membuat dompet baru dengan saldo awal (initial_balance)
  Future<void> createWallet(
    Wallet wallet, {
    int? initialBalance,
    int? colorValue,
    String? iconCode,
  });

  /// Memperbarui informasi dompet (nama, tipe, dll)
  Future<void> updateWallet(Wallet wallet);

  /// Mengarsipkan dompet (is_archived = 1, archived_at = now)
  Future<void> archiveWallet(String id);

  /// Membatalkan pengarsipan dompet (is_archived = 0, archived_at = null)
  Future<void> unarchiveWallet(String id);

  /// Mengambil saldo riil dompet (saldo awal + akumulasi transaksi non-deleted)
  Future<int> getCalculatedBalance(String id);

  /// Menyelesaikan rekonsiliasi dompet ambigu dengan mengalokasikan saldo awal
  /// ke jurnal terkait dan membuat dompet pendamping jika diperlukan
  Future<void> reconcileWallet({
    required String walletId,
    required Map<String, int> initialBalanceByJournal,
  });

  /// Reactive stream untuk memantau perubahan dompet secara real-time
  Stream<List<Wallet>> watchWallets({bool includeArchived = false, String? journalId});
}
