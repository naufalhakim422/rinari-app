import '../../models/exchange_rate.dart';

abstract class ExchangeRateRepository {
  /// Mengambil semua riwayat kurs mata uang
  Future<List<ExchangeRate>> getAllRates();

  /// Mengambil kurs efektif terbaru antara base currency dan target currency
  Future<ExchangeRate?> getLatestRate(String baseCurrency, String targetCurrency);

  /// Menyisipkan rekaman kurs baru (append-only)
  Future<void> createRate(ExchangeRate rate);

  /// Reactive stream untuk memantau pembaruan kurs secara real-time
  Stream<List<ExchangeRate>> watchRates();
}
