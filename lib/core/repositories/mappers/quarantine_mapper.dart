import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/quarantined_transaction.dart';
import 'category_mapper.dart';

class QuarantineMapper {
  static QuarantineStatus mapStatusToDomain(String dbStatus) {
    switch (dbStatus.toUpperCase()) {
      case 'QUARANTINED':
        return QuarantineStatus.quarantined;
      case 'RECOVERED':
        return QuarantineStatus.recovered;
      case 'DISCARDED':
        return QuarantineStatus.discarded;
      default:
        return QuarantineStatus.quarantined;
    }
  }

  static String mapStatusToDb(QuarantineStatus domainStatus) {
    switch (domainStatus) {
      case QuarantineStatus.quarantined:
        return 'QUARANTINED';
      case QuarantineStatus.recovered:
        return 'RECOVERED';
      case QuarantineStatus.discarded:
        return 'DISCARDED';
    }
  }

  static QuarantinedTransaction toDomain(QuarantinedTransactionEntry entry) {
    return QuarantinedTransaction(
      id: entry.id,
      legacyTransactionId: entry.legacyTransactionId,
      walletId: entry.walletId,
      journalId: entry.journalId,
      categoryId: entry.categoryId,
      type: CategoryMapper.mapTypeToDomain(entry.type),
      amount: entry.amount,
      originalCurrencyCode: entry.originalCurrencyCode,
      description: entry.description,
      rawInputText: entry.rawInputText,
      quarantineReason: entry.quarantineReason,
      quarantinedAt: DateTime.fromMillisecondsSinceEpoch(entry.quarantinedAt, isUtc: true),
      status: mapStatusToDomain(entry.status),
      resolvedTransactionId: entry.resolvedTransactionId,
      resolvedBy: entry.resolvedBy,
      resolvedAt: entry.resolvedAt != null
          ? DateTime.fromMillisecondsSinceEpoch(entry.resolvedAt!, isUtc: true)
          : null,
      resolvedTimestamp: entry.resolvedTimestamp != null
          ? DateTime.fromMillisecondsSinceEpoch(entry.resolvedTimestamp!, isUtc: true)
          : null,
      resolvedTimezoneName: entry.resolvedTimezoneName,
      resolvedTimezoneOffsetMinutes: entry.resolvedTimezoneOffsetMinutes,
      resolvedConvertedAmount: entry.resolvedConvertedAmount,
      resolvedExchangeRateScaled: entry.resolvedExchangeRateScaled,
    );
  }

  static QuarantinedTransactionEntriesCompanion toCompanion(QuarantinedTransaction domain) {
    return QuarantinedTransactionEntriesCompanion(
      id: Value(domain.id),
      legacyTransactionId: Value(domain.legacyTransactionId),
      walletId: Value(domain.walletId),
      journalId: Value(domain.journalId),
      categoryId: Value(domain.categoryId),
      type: Value(CategoryMapper.mapTypeToDb(domain.type)),
      amount: Value(domain.amount),
      originalCurrencyCode: Value(domain.originalCurrencyCode.toUpperCase()),
      description: Value(domain.description),
      rawInputText: Value(domain.rawInputText),
      quarantineReason: Value(domain.quarantineReason),
      quarantinedAt: Value(domain.quarantinedAt.toUtc().millisecondsSinceEpoch),
      status: Value(mapStatusToDb(domain.status)),
      resolvedTransactionId: Value(domain.resolvedTransactionId),
      resolvedBy: Value(domain.resolvedBy),
      resolvedAt: Value(domain.resolvedAt?.toUtc().millisecondsSinceEpoch),
      resolvedTimestamp: Value(domain.resolvedTimestamp?.toUtc().millisecondsSinceEpoch),
      resolvedTimezoneName: Value(domain.resolvedTimezoneName),
      resolvedTimezoneOffsetMinutes: Value(domain.resolvedTimezoneOffsetMinutes),
      resolvedConvertedAmount: Value(domain.resolvedConvertedAmount),
      resolvedExchangeRateScaled: Value(domain.resolvedExchangeRateScaled),
    );
  }
}
