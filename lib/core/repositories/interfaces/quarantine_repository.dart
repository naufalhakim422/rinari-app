import '../../models/quarantined_transaction.dart';
import '../../models/transaction_item.dart';

abstract class QuarantineRepository {
  /// Mengambil daftar transaksi karantina berdasarkan filter status opsional
  Future<List<QuarantinedTransaction>> getQuarantined({QuarantineStatus? status});

  /// Mengambil data karantina spesifik berdasarkan ID
  Future<QuarantinedTransaction?> getById(String id);

  /// Menyisipkan rekaman karantina baru
  Future<void> insertQuarantine(QuarantinedTransaction item);

  /// Memulihkan transaksi karantina secara atomik (menyisipkan transaksi hasil recovery dan memperbarui status karantina)
  Future<void> recoverQuarantine({
    required String quarantineId,
    required TransactionItem recoveredTx,
    required String resolvedBy,
    String? note,
  });

  /// Mengabaikan/membuang transaksi karantina (status = DISCARDED)
  Future<void> discardQuarantine({
    required String quarantineId,
    required String resolvedBy,
    required String discardReason,
    String? note,
  });

  /// Reactive stream untuk memantau perubahan data karantina secara real-time
  Stream<List<QuarantinedTransaction>> watchQuarantined({QuarantineStatus? status});
}
