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
    int? exchangeRateScaled,
    int? convertedAmount,
  }) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final isNoteFlag = item.isNote || item.type == TransactionType.note;

    if (!isNoteFlag && item.amount != item.amount.roundToDouble()) {
      throw ArgumentError(
        'FRACTIONAL_AMOUNT_NOT_SUPPORTED: Nominal pecahan (${item.amount}) tidak didukung pada skema penyimpanan whole-unit integer SQLite RINARI.',
      );
    }

    final existing = await (db.select(db.transactionEntries)
          ..where((t) => t.id.equals(item.id)))
        .getSingleOrNull();

    if (existing != null &&
        existing.walletId != null &&
        item.walletId.isNotEmpty &&
        existing.walletId != item.walletId) {
      final oldWallet = await (db.select(db.walletEntries)
            ..where((t) => t.id.equals(existing.walletId!)))
          .getSingleOrNull();
      final newWallet = await (db.select(db.walletEntries)
            ..where((t) => t.id.equals(item.walletId)))
          .getSingleOrNull();
      if (oldWallet != null &&
          newWallet != null &&
          oldWallet.currencyCode.toUpperCase() != newWallet.currencyCode.toUpperCase()) {
        throw ArgumentError(
          'TX_WALLET_CURRENCY_MISMATCH: Transaksi tidak dapat dipindahkan antar dompet dengan mata uang berbeda (${oldWallet.currencyCode.toUpperCase()} -> ${newWallet.currencyCode.toUpperCase()}).',
        );
      }
    }

    final String? resolvedOrig =
        (originalCurrencyCode ?? item.originalCurrencyCode ?? existing?.originalCurrencyCode)?.toUpperCase();
    final String? resolvedConv =
        (convertedCurrencyCode ?? item.convertedCurrencyCode ?? existing?.convertedCurrencyCode)?.toUpperCase();

    if (existing != null && item.walletId.isNotEmpty && resolvedConv != null) {
      final targetWallet = await (db.select(db.walletEntries)
            ..where((t) => t.id.equals(item.walletId)))
          .getSingleOrNull();
      if (targetWallet != null &&
          targetWallet.currencyCode.toUpperCase() != resolvedConv) {
        throw ArgumentError(
          'TX_WALLET_CURRENCY_MISMATCH: Mata uang konversi transaksi ($resolvedConv) tidak cocok dengan dompet sasaran (${targetWallet.currencyCode.toUpperCase()}).',
        );
      }
    }

    final int amt = isNoteFlag ? 0 : item.amount.round();
    final int resolvedConvAmount;
    final int? resolvedRateScaled;

    if (isNoteFlag) {
      resolvedConvAmount = 0;
      resolvedRateScaled = 100000000;
    } else if (resolvedOrig != null && resolvedConv != null && resolvedOrig != resolvedConv) {
      final int? existingAmt = existing?.amount;
      final int? existingConv = existing?.convertedAmount;
      final bool hasExplicitConv = convertedAmount != null ||
          (item.convertedAmount != null && item.convertedAmount != existingConv);
      if (existingAmt != null && amt != existingAmt && !hasExplicitConv) {
        throw ArgumentError(
          'CROSS_CURRENCY_AMOUNT_EDIT_REQUIRES_CONVERTED_AMOUNT: Mengubah nominal transaksi lintas mata uang ($resolvedOrig -> $resolvedConv) memerlukan convertedAmount yang eksplisit.',
        );
      }
      final int? candidateConv = convertedAmount ?? item.convertedAmount ?? existingConv;
      final int? candidateRate = exchangeRateScaled ?? item.exchangeRateScaled ?? existing?.exchangeRateScaled;
      if (candidateConv == null || candidateConv <= 0 || candidateRate == null || candidateRate <= 0) {
        throw ArgumentError(
          'FX_METADATA_REQUIRED: Transaksi lintas mata uang ($resolvedOrig -> $resolvedConv) wajib mempertahankan convertedAmount dan exchangeRateScaled yang valid.',
        );
      }
      resolvedConvAmount = candidateConv;
      resolvedRateScaled = candidateRate;
    } else {
      resolvedConvAmount = convertedAmount ?? amt;
      resolvedRateScaled = exchangeRateScaled ?? (existing != null ? 100000000 : null);
    }

    final companion = TransactionEntriesCompanion(
      walletId: Value(item.walletId.isNotEmpty ? item.walletId : null),
      journalId: Value(item.journalId),
      categoryId: Value(item.categoryId.isNotEmpty ? item.categoryId : null),
      type: Value(CategoryMapper.mapTypeToDb(item.type)),
      amount: Value(amt),
      convertedAmount: Value(resolvedConvAmount),
      originalCurrencyCode: resolvedOrig != null
          ? Value(resolvedOrig)
          : const Value.absent(),
      convertedCurrencyCode: resolvedConv != null
          ? Value(isNoteFlag && resolvedOrig != null ? resolvedOrig : resolvedConv)
          : const Value.absent(),
      exchangeRateScaled: resolvedRateScaled != null
          ? Value(resolvedRateScaled)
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
        COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND journal_id = ? AND type = 'INCOME' AND is_deleted = 0 AND is_note = 0), 0) - 
        COALESCE((SELECT SUM(converted_amount) FROM transactions WHERE wallet_id = ? AND journal_id = ? AND type = 'EXPENSE' AND is_deleted = 0 AND is_note = 0), 0) AS current_balance;
      ''',
      variables: [
        Variable.withInt(wallet.initialBalance),
        Variable.withString(walletId),
        Variable.withString(wallet.journalId),
        Variable.withString(walletId),
        Variable.withString(wallet.journalId),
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
