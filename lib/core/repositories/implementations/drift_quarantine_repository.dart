import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/quarantined_transaction.dart';
import '../../models/transaction_item.dart';
import '../interfaces/quarantine_repository.dart';
import '../mappers/quarantine_mapper.dart';
import '../mappers/transaction_mapper.dart';

class DriftQuarantineRepository implements QuarantineRepository {
  final RinariDatabase db;

  DriftQuarantineRepository(this.db);

  @override
  Future<List<QuarantinedTransaction>> getQuarantined({QuarantineStatus? status}) async {
    final query = db.select(db.quarantinedTransactionEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.quarantinedAt, mode: OrderingMode.desc),
      ]);

    if (status != null) {
      query.where((t) => t.status.equals(QuarantineMapper.mapStatusToDb(status)));
    }

    final rows = await query.get();
    return rows.map(QuarantineMapper.toDomain).toList();
  }

  @override
  Future<QuarantinedTransaction?> getById(String id) async {
    final query = db.select(db.quarantinedTransactionEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row != null ? QuarantineMapper.toDomain(row) : null;
  }

  @override
  Future<void> insertQuarantine(QuarantinedTransaction item) async {
    final companion = QuarantineMapper.toCompanion(item);
    await db.into(db.quarantinedTransactionEntries).insert(companion);
  }

  @override
  Future<void> recoverQuarantine({
    required String quarantineId,
    required TransactionItem recoveredTx,
    required String resolvedBy,
    String? note,
  }) async {
    await db.transaction(() async {
      // 1. Sisipkan transaksi hasil pemulihan ke tabel transaksi utama
      final txCompanion = TransactionMapper.toCompanion(recoveredTx);
      await db.into(db.transactionEntries).insert(txCompanion);

      // 2. Perbarui status rekaman karantina menjadi RECOVERED
      final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      await (db.update(db.quarantinedTransactionEntries)..where((t) => t.id.equals(quarantineId))).write(
        QuarantinedTransactionEntriesCompanion(
          status: const Value('RECOVERED'),
          resolvedTransactionId: Value(recoveredTx.id),
          resolvedBy: Value(resolvedBy),
          resolvedAt: Value(nowMs),
          resolvedTimestamp: Value(recoveredTx.timestamp.millisecondsSinceEpoch),
          resolvedTimezoneName: const Value('Asia/Jakarta'),
          resolvedTimezoneOffsetMinutes: Value(recoveredTx.timestamp.timeZoneOffset.inMinutes.clamp(-720, 840)),
          resolvedConvertedAmount: Value(recoveredTx.amount.round()),
          resolvedExchangeRateScaled: const Value(100000000),
        ),
      );
    });
  }

  @override
  Future<void> discardQuarantine({
    required String quarantineId,
    required String resolvedBy,
    required String discardReason,
    String? note,
  }) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.quarantinedTransactionEntries)..where((t) => t.id.equals(quarantineId))).write(
      QuarantinedTransactionEntriesCompanion(
        status: const Value('DISCARDED'),
        resolvedBy: Value(resolvedBy),
        resolvedAt: Value(nowMs),
        resolvedTransactionId: const Value(null),
        resolvedTimestamp: const Value(null),
        resolvedTimezoneName: const Value(null),
        resolvedTimezoneOffsetMinutes: const Value(null),
        resolvedConvertedAmount: const Value(null),
        resolvedExchangeRateScaled: const Value(null),
      ),
    );
  }

  @override
  Stream<List<QuarantinedTransaction>> watchQuarantined({QuarantineStatus? status}) {
    final query = db.select(db.quarantinedTransactionEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.quarantinedAt, mode: OrderingMode.desc),
      ]);

    if (status != null) {
      query.where((t) => t.status.equals(QuarantineMapper.mapStatusToDb(status)));
    }

    return query.watch().map((rows) => rows.map(QuarantineMapper.toDomain).toList());
  }
}
