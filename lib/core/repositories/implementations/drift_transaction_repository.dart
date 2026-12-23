import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/category_item.dart';
import '../../models/transaction_item.dart';
import '../interfaces/transaction_repository.dart';
import '../mappers/category_mapper.dart';
import '../mappers/transaction_mapper.dart';

class DriftTransactionRepository implements TransactionRepository {
  final RinariDatabase db;

  DriftTransactionRepository(this.db);

  @override
  Future<List<TransactionItem>> getTransactions({
    String? journalId,
    String? walletId,
    bool includeDeleted = false,
  }) async {
    final query = db.select(db.transactionEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.timestamp, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ]);

    if (!includeDeleted) {
      query.where((t) => t.isDeleted.equals(0));
    }
    if (journalId != null) {
      query.where((t) => t.journalId.equals(journalId));
    }
    if (walletId != null) {
      query.where((t) => t.walletId.equals(walletId));
    }

    final rows = await query.get();
    return rows.map(TransactionMapper.toDomain).toList();
  }

  @override
  Future<TransactionItem?> getTransactionById(String id) async {
    final query = db.select(db.transactionEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row != null ? TransactionMapper.toDomain(row) : null;
  }

  @override
  Future<void> createTransaction(
    TransactionItem item, {
    String? syncStatus,
    String? originalCurrencyCode,
    String? convertedCurrencyCode,
    int? exchangeRateScaled,
    int? convertedAmount,
  }) async {
    final companion = TransactionMapper.toCompanion(
      item,
      syncStatus: syncStatus,
      originalCurrencyCode: originalCurrencyCode,
      convertedCurrencyCode: convertedCurrencyCode,
      exchangeRateScaled: exchangeRateScaled,
      convertedAmount: convertedAmount,
    );
    await db.into(db.transactionEntries).insert(companion);
  }

  @override
  Future<void> updateTransaction(
    TransactionItem item, {
    String? syncStatus,
    String? originalCurrencyCode,
    String? convertedCurrencyCode,
  }) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final isNoteFlag = item.isNote || item.type == TransactionType.note;

    if (!isNoteFlag && item.amount != item.amount.roundToDouble()) {
      throw ArgumentError(
        'FRACTIONAL_AMOUNT_NOT_SUPPORTED: Nominal pecahan (${item.amount}) tidak didukung pada skema penyimpanan whole-unit integer SQLite RINARI.',
      );
    }

    final companion = TransactionEntriesCompanion(
      walletId: Value(item.walletId.isNotEmpty ? item.walletId : null),
      journalId: Value(item.journalId),
      categoryId: Value(item.categoryId.isNotEmpty ? item.categoryId : null),
      type: Value(CategoryMapper.mapTypeToDb(item.type)),
      amount: Value(isNoteFlag ? 0 : item.amount.round()),
      convertedAmount: Value(isNoteFlag ? 0 : item.amount.round()),
      originalCurrencyCode: originalCurrencyCode != null
          ? Value(originalCurrencyCode.toUpperCase())
          : const Value.absent(),
      convertedCurrencyCode: convertedCurrencyCode != null
          ? Value(convertedCurrencyCode.toUpperCase())
          : const Value.absent(),
      timestamp: Value(item.timestamp.millisecondsSinceEpoch),
      timezoneName:
          item.timezoneName != null && item.timezoneName!.trim().isNotEmpty
              ? Value(item.timezoneName!.trim())
              : const Value.absent(),
      timezoneOffsetMinutes: Value((item.timezoneOffsetMinutes ??
              (item.timestamp.isUtc
                  ? 0
                  : item.timestamp.timeZoneOffset.inMinutes))
          .clamp(-720, 840)),
      description: Value(item.description),
      rawInputText: Value(item.rawInputText),
      syncStatus: Value(syncStatus ?? 'PENDING'),
      updatedAt: Value(nowMs),
    );

    await (db.update(db.transactionEntries)..where((t) => t.id.equals(item.id))).write(companion);
  }

  @override
  Future<void> softDeleteTransaction(String id) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.transactionEntries)..where((t) => t.id.equals(id))).write(
      TransactionEntriesCompanion(
        isDeleted: const Value(1),
        deletedAt: Value(nowMs),
        syncStatus: const Value('PENDING'),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> restoreTransaction(String id) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.transactionEntries)..where((t) => t.id.equals(id))).write(
      TransactionEntriesCompanion(
        isDeleted: const Value(0),
        deletedAt: const Value(null),
        syncStatus: const Value('PENDING'),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> createReversal({
    required String targetTransactionId,
    required String reversalTransactionId,
    required DateTime timestamp,
    String? description,
  }) async {
    await db.transaction(() async {
      // 1. Ambil target transaksi penyesuaian sistem
      final target = await (db.select(db.transactionEntries)..where((t) => t.id.equals(targetTransactionId))).getSingleOrNull();
      if (target == null) {
        throw ArgumentError('REVERSAL_TARGET_NOT_FOUND: Transaksi target tidak ditemukan.');
      }

      final reversalTimestampMs = timestamp.toUtc().millisecondsSinceEpoch;
      final reversalType = target.type == 'INCOME' ? 'EXPENSE' : 'INCOME';

      // 2. Buat transaksi reversal fisik
      // Catatan: trg_apply_reversal_atomic akan otomatis mengubah is_reversed = 1 pada target
      await db.into(db.transactionEntries).insert(
        TransactionEntriesCompanion(
          id: Value(reversalTransactionId),
          walletId: Value(target.walletId),
          journalId: Value(target.journalId),
          categoryId: Value(target.categoryId),
          type: Value(reversalType),
          amount: Value(target.amount),
          convertedAmount: Value(target.convertedAmount),
          originalCurrencyCode: Value(target.originalCurrencyCode),
          convertedCurrencyCode: Value(target.convertedCurrencyCode),
          exchangeRateScaled: Value(target.exchangeRateScaled),
          timestamp: Value(reversalTimestampMs),
          timezoneName: Value(target.timezoneName),
          timezoneOffsetMinutes: Value(target.timezoneOffsetMinutes),
          description: Value(description ?? 'Reversal of ${target.id}'),
          rawInputText: Value(target.rawInputText),
          syncStatus: const Value('PENDING'),
          isNote: const Value(0),
          isSystemAdjustment: const Value(0),
          isReversal: const Value(1),
          reversalOfTransactionId: Value(target.id),
          isReversed: const Value(0),
          isDeleted: const Value(0),
          deletedAt: const Value(null),
          createdAt: Value(reversalTimestampMs), // Wajib sama persis dengan timestamp
          updatedAt: Value(reversalTimestampMs),
        ),
      );
    });
  }

  @override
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
  }) async {
    final nowMs = timestamp.toUtc().millisecondsSinceEpoch;
    final curr = currencyCode.toUpperCase();

    await db.into(db.transactionEntries).insert(
      TransactionEntriesCompanion(
        id: Value(id),
        walletId: Value(walletId),
        journalId: Value(journalId),
        categoryId: Value(categoryId),
        type: Value(CategoryMapper.mapTypeToDb(type)),
        amount: Value(amount),
        convertedAmount: Value(amount),
        originalCurrencyCode: Value(curr),
        convertedCurrencyCode: Value(curr),
        exchangeRateScaled: const Value(100000000),
        timestamp: Value(nowMs),
        timezoneName: const Value('Asia/Jakarta'),
        timezoneOffsetMinutes: const Value(420),
        description: Value(description),
        rawInputText: const Value(null),
        syncStatus: const Value('PENDING'),
        isNote: const Value(0),
        isSystemAdjustment: const Value(1),
        isReversal: const Value(0),
        reversalOfTransactionId: const Value(null),
        isReversed: const Value(0),
        isDeleted: const Value(0),
        deletedAt: const Value(null),
        createdAt: Value(nowMs),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<int> calculateWalletBalance(String walletId) async {
    final wallet = await (db.select(db.walletEntries)..where((t) => t.id.equals(walletId))).getSingleOrNull();
    if (wallet == null) return 0;

    final result = await db.customSelect(
      '''
      SELECT 
        ? + 
        COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND type = 'INCOME' AND is_deleted = 0 AND is_note = 0), 0) - 
        COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND type = 'EXPENSE' AND is_deleted = 0 AND is_note = 0), 0) AS current_balance;
      ''',
      variables: [
        Variable.withInt(wallet.initialBalance),
        Variable.withString(walletId),
        Variable.withString(walletId),
      ],
      readsFrom: {db.transactionEntries, db.walletEntries},
    ).getSingle();

    return result.read<int>('current_balance');
  }

  @override
  Stream<List<TransactionItem>> watchTransactions({
    String? journalId,
    String? walletId,
    bool includeDeleted = false,
  }) {
    final query = db.select(db.transactionEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.timestamp, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ]);

    if (!includeDeleted) {
      query.where((t) => t.isDeleted.equals(0));
    }
    if (journalId != null) {
      query.where((t) => t.journalId.equals(journalId));
    }
    if (walletId != null) {
      query.where((t) => t.walletId.equals(walletId));
    }

    return query.watch().map((rows) => rows.map(TransactionMapper.toDomain).toList());
  }
}
