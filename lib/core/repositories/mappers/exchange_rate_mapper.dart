import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/exchange_rate.dart';

class ExchangeRateMapper {
  static ExchangeRate toDomain(ExchangeRateEntry entry) {
    return ExchangeRate(
      id: entry.id,
      baseCurrency: entry.baseCurrency,
      targetCurrency: entry.targetCurrency,
      rateScaled: entry.rateScaled,
      effectiveDate: DateTime.fromMillisecondsSinceEpoch(entry.effectiveDate, isUtc: true),
      createdAt: DateTime.fromMillisecondsSinceEpoch(entry.createdAt, isUtc: true),
    );
  }

  static ExchangeRateEntriesCompanion toCompanion(ExchangeRate domain) {
    return ExchangeRateEntriesCompanion(
      id: Value(domain.id),
      baseCurrency: Value(domain.baseCurrency.toUpperCase()),
      targetCurrency: Value(domain.targetCurrency.toUpperCase()),
      rateScaled: Value(domain.rateScaled),
      effectiveDate: Value(domain.effectiveDate.toUtc().millisecondsSinceEpoch),
      createdAt: Value(domain.createdAt.toUtc().millisecondsSinceEpoch),
    );
  }
}
