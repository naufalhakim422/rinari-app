import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/category_item.dart';
import '../../models/transaction_item.dart';
import '../../utils/transaction_calendar.dart';
import 'category_mapper.dart';

class TransactionMapper {
  static TransactionItem toDomain(TransactionEntry entry) {
    return TransactionItem(
      id: entry.id,
      description: entry.description,
      amount: entry.isNote == 1 ? 0.0 : entry.amount.toDouble(),
      type: CategoryMapper.mapTypeToDomain(entry.type),
      categoryId: entry.categoryId ?? '',
      walletId: entry.walletId ?? '',
      journalId: entry.journalId,
      timestamp: DateTime.fromMillisecondsSinceEpoch(entry.timestamp, isUtc: true),
      timezoneName: entry.timezoneName,
      timezoneOffsetMinutes: entry.timezoneOffsetMinutes,
      rawInputText: entry.rawInputText,
      isNote: entry.isNote == 1,
      originalCurrencyCode: entry.originalCurrencyCode,
      convertedCurrencyCode: entry.convertedCurrencyCode,
      convertedAmount: entry.isNote == 1 ? 0 : entry.convertedAmount,
      exchangeRateScaled: entry.exchangeRateScaled,
    );
  }

  static TransactionEntriesCompanion toCompanion(
    TransactionItem domain, {
    String? originalCurrencyCode,
    String? convertedCurrencyCode,
    int? exchangeRateScaled,
    int? convertedAmount,
    String? timezoneName,
    int? timezoneOffsetMinutes,
    String? syncStatus,
    int? isSystemAdjustment,
    int? isReversal,
    String? reversalOfTransactionId,
    int? isReversed,
    int? isDeleted,
    DateTime? deletedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final createdMs = createdAt?.toUtc().millisecondsSinceEpoch ?? nowMs;
    final int rawUpdatedMs = updatedAt?.toUtc().millisecondsSinceEpoch ?? nowMs;
    final updatedMs = rawUpdatedMs >= createdMs ? rawUpdatedMs : createdMs;
    final isNoteFlag = domain.isNote || domain.type == TransactionType.note;

    final origCurrency = (originalCurrencyCode ?? domain.originalCurrencyCode ?? 'IDR').toUpperCase();
    final convCurrency = (convertedCurrencyCode ?? domain.convertedCurrencyCode ?? origCurrency).toUpperCase();
    final int resolvedOffset = (timezoneOffsetMinutes ??
            domain.timezoneOffsetMinutes ??
            (domain.timestamp.isUtc
                ? 0
                : domain.timestamp.timeZoneOffset.inMinutes))
        .clamp(-720, 840);
    final String resolvedTimezoneName =
        (timezoneName != null && timezoneName.trim().isNotEmpty)
            ? timezoneName.trim()
            : ((domain.timezoneName != null &&
                    domain.timezoneName!.trim().isNotEmpty)
                ? domain.timezoneName!.trim()
                : formatOffsetTimezoneName(resolvedOffset));

    if (isNoteFlag) {
      return TransactionEntriesCompanion(
        id: Value(domain.id),
        walletId: Value(domain.walletId.isNotEmpty ? domain.walletId : null),
        journalId: Value(domain.journalId),
        categoryId: Value(domain.categoryId.isNotEmpty ? domain.categoryId : null),
        type: const Value('NOTE'),
        amount: const Value(0),
        convertedAmount: const Value(0),
        originalCurrencyCode: Value(origCurrency),
        convertedCurrencyCode: Value(origCurrency), // Identical for NOTE contract
        exchangeRateScaled: const Value(100000000),
        timestamp: Value(domain.timestamp.millisecondsSinceEpoch),
        timezoneName: Value(resolvedTimezoneName),
        timezoneOffsetMinutes: Value(resolvedOffset),
        description: Value(domain.description),
        rawInputText: Value(domain.rawInputText),
        syncStatus: Value(syncStatus ?? 'PENDING'),
        isNote: const Value(1),
        isSystemAdjustment: const Value(0),
        isReversal: const Value(0),
        reversalOfTransactionId: const Value(null),
        isReversed: const Value(0),
        isDeleted: Value(isDeleted ?? 0),
        deletedAt: Value(deletedAt?.toUtc().millisecondsSinceEpoch),
        createdAt: Value(createdMs),
        updatedAt: Value(updatedMs),
      );
    }

    if (!isNoteFlag && domain.amount != domain.amount.roundToDouble()) {
      throw ArgumentError(
        'FRACTIONAL_AMOUNT_NOT_SUPPORTED: Nominal pecahan (${domain.amount}) tidak didukung pada skema penyimpanan whole-unit integer SQLite RINARI.',
      );
    }

    final amt = domain.amount.round();
    final int? explicitConvAmt = convertedAmount ?? domain.convertedAmount;
    final int? explicitRateScaled = exchangeRateScaled ?? domain.exchangeRateScaled;
    final int convAmt;
    final int rateScaled;

    if (origCurrency == convCurrency) {
      convAmt = convertedAmount ?? amt;
      rateScaled = exchangeRateScaled ?? 100000000;
    } else {
      if (explicitConvAmt == null || explicitConvAmt <= 0 || explicitRateScaled == null || explicitRateScaled <= 0) {
        throw ArgumentError(
          'FX_METADATA_REQUIRED: Transaksi lintas mata uang ($origCurrency -> $convCurrency) wajib menyertakan convertedAmount dan exchangeRateScaled yang valid.',
        );
      }
      convAmt = explicitConvAmt;
      rateScaled = explicitRateScaled;
    }

    return TransactionEntriesCompanion(
      id: Value(domain.id),
      walletId: Value(domain.walletId),
      journalId: Value(domain.journalId),
      categoryId: Value(domain.categoryId),
      type: Value(CategoryMapper.mapTypeToDb(domain.type)),
      amount: Value(amt),
      convertedAmount: Value(convAmt),
      originalCurrencyCode: Value(origCurrency),
      convertedCurrencyCode: Value(convCurrency),
      exchangeRateScaled: Value(rateScaled),
      timestamp: Value(domain.timestamp.millisecondsSinceEpoch),
      timezoneName: Value(resolvedTimezoneName),
      timezoneOffsetMinutes: Value(resolvedOffset),
      description: Value(domain.description),
      rawInputText: Value(domain.rawInputText),
      syncStatus: Value(syncStatus ?? 'PENDING'),
      isNote: const Value(0),
      isSystemAdjustment: Value(isSystemAdjustment ?? 0),
      isReversal: Value(isReversal ?? 0),
      reversalOfTransactionId: Value(reversalOfTransactionId),
      isReversed: Value(isReversed ?? 0),
      isDeleted: Value(isDeleted ?? 0),
      deletedAt: Value(deletedAt?.toUtc().millisecondsSinceEpoch),
      createdAt: Value(createdMs),
      updatedAt: Value(updatedMs),
    );
  }
}
