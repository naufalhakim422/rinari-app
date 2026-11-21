class ExchangeRate {
  final String id;
  final String baseCurrency;
  final String targetCurrency;
  final int rateScaled; // Scaled by 10^8 (e.g., 1600000000000 for 16,000.0)
  final DateTime effectiveDate;
  final DateTime createdAt;

  const ExchangeRate({
    required this.id,
    required this.baseCurrency,
    required this.targetCurrency,
    required this.rateScaled,
    required this.effectiveDate,
    required this.createdAt,
  });

  /// Mengembalikan nilai desimal kurs untuk keperluan kalkulasi tampilan
  double get rate => rateScaled / 100000000.0;

  ExchangeRate copyWith({
    String? id,
    String? baseCurrency,
    String? targetCurrency,
    int? rateScaled,
    DateTime? effectiveDate,
    DateTime? createdAt,
  }) {
    return ExchangeRate(
      id: id ?? this.id,
      baseCurrency: baseCurrency ?? this.baseCurrency,
      targetCurrency: targetCurrency ?? this.targetCurrency,
      rateScaled: rateScaled ?? this.rateScaled,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
