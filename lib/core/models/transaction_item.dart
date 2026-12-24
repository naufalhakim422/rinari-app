import 'category_item.dart';
export 'category_item.dart' show TransactionType;

class TransactionItem {
  final String id;
  final String description;
  final double amount; // 0.0 jika bertipe note
  final TransactionType type;
  final String categoryId;
  final String walletId;
  final String journalId;
  final DateTime timestamp;
  final String? timezoneName;
  final int? timezoneOffsetMinutes;
  final String? rawInputText;
  final bool isNote;
  final String? originalCurrencyCode;
  final String? convertedCurrencyCode;
  final int? convertedAmount;
  final int? exchangeRateScaled;

  const TransactionItem({
    required this.id,
    required this.description,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.walletId,
    required this.journalId,
    required this.timestamp,
    this.timezoneName,
    this.timezoneOffsetMinutes,
    this.rawInputText,
    this.isNote = false,
    this.originalCurrencyCode,
    this.convertedCurrencyCode,
    this.convertedAmount,
    this.exchangeRateScaled,
  });

  /// Nominal efektif pada mata uang dompet sasaran (satuan integer terkecil).
  int get effectiveWalletAmount =>
      (isNote || type == TransactionType.note) ? 0 : (convertedAmount ?? amount.round());

  /// Mengembalikan komponen tanggal-jam kalender pada zona waktu saat transaksi dibuat
  /// tanpa bergeser oleh perubahan zona waktu perangkat.
  DateTime get wallClockDateTime {
    final int? offset = timezoneOffsetMinutes;
    if (offset != null) {
      return DateTime.fromMillisecondsSinceEpoch(
        timestamp.millisecondsSinceEpoch + offset * 60000,
        isUtc: true,
      );
    }
    return timestamp.isUtc ? timestamp.toLocal() : timestamp;
  }

  TransactionItem copyWith({
    String? id,
    String? description,
    double? amount,
    TransactionType? type,
    String? categoryId,
    String? walletId,
    String? journalId,
    DateTime? timestamp,
    String? timezoneName,
    int? timezoneOffsetMinutes,
    String? rawInputText,
    bool? isNote,
    String? originalCurrencyCode,
    String? convertedCurrencyCode,
    int? convertedAmount,
    int? exchangeRateScaled,
  }) {
    return TransactionItem(
      id: id ?? this.id,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      walletId: walletId ?? this.walletId,
      journalId: journalId ?? this.journalId,
      timestamp: timestamp ?? this.timestamp,
      timezoneName: timezoneName ?? this.timezoneName,
      timezoneOffsetMinutes:
          timezoneOffsetMinutes ?? this.timezoneOffsetMinutes,
      rawInputText: rawInputText ?? this.rawInputText,
      isNote: isNote ?? this.isNote,
      originalCurrencyCode: originalCurrencyCode ?? this.originalCurrencyCode,
      convertedCurrencyCode: convertedCurrencyCode ?? this.convertedCurrencyCode,
      convertedAmount: convertedAmount ?? this.convertedAmount,
      exchangeRateScaled: exchangeRateScaled ?? this.exchangeRateScaled,
    );
  }
}
