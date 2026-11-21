import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/exchange_rate.dart';
import '../interfaces/exchange_rate_repository.dart';
import '../mappers/exchange_rate_mapper.dart';

class DriftExchangeRateRepository implements ExchangeRateRepository {
  final RinariDatabase db;

  DriftExchangeRateRepository(this.db);

  @override
  Future<List<ExchangeRate>> getAllRates() async {
    final query = db.select(db.exchangeRateEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.effectiveDate, mode: OrderingMode.desc),
      ]);
    final rows = await query.get();
    return rows.map(ExchangeRateMapper.toDomain).toList();
  }

  @override
  Future<ExchangeRate?> getLatestRate(String baseCurrency, String targetCurrency) async {
    final query = db.select(db.exchangeRateEntries)
      ..where((t) =>
          t.baseCurrency.equals(baseCurrency.toUpperCase()) &
          t.targetCurrency.equals(targetCurrency.toUpperCase()))
      ..orderBy([
        (t) => OrderingTerm(expression: t.effectiveDate, mode: OrderingMode.desc),
      ])
      ..limit(1);

    final row = await query.getSingleOrNull();
    return row != null ? ExchangeRateMapper.toDomain(row) : null;
  }

  @override
  Future<void> createRate(ExchangeRate rate) async {
    final companion = ExchangeRateMapper.toCompanion(rate);
    await db.into(db.exchangeRateEntries).insert(companion);
  }

  @override
  Stream<List<ExchangeRate>> watchRates() {
    final query = db.select(db.exchangeRateEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.effectiveDate, mode: OrderingMode.desc),
      ]);
    return query.watch().map((rows) => rows.map(ExchangeRateMapper.toDomain).toList());
  }
}
