import 'category_item.dart';

enum QuarantineStatus { quarantined, recovered, discarded }

class QuarantinedTransaction {
  final String id;
  final String legacyTransactionId;
  final String? walletId;
  final String journalId;
  final String? categoryId;
  final TransactionType type;
  final int amount; // Satuan integer terkecil
  final String originalCurrencyCode;
  final String description;
  final String? rawInputText;
  final String quarantineReason;
  final DateTime quarantinedAt;
  final QuarantineStatus status;
  final String? resolvedTransactionId;
  final String? resolvedBy;
  final DateTime? resolvedAt;
  final DateTime? resolvedTimestamp;
  final String? resolvedTimezoneName;
  final int? resolvedTimezoneOffsetMinutes;
  final int? resolvedConvertedAmount;
  final int? resolvedExchangeRateScaled;

  const QuarantinedTransaction({
    required this.id,
    required this.legacyTransactionId,
    this.walletId,
    required this.journalId,
    this.categoryId,
    required this.type,
    required this.amount,
    required this.originalCurrencyCode,
    required this.description,
    this.rawInputText,
    required this.quarantineReason,
    required this.quarantinedAt,
    this.status = QuarantineStatus.quarantined,
    this.resolvedTransactionId,
    this.resolvedBy,
    this.resolvedAt,
    this.resolvedTimestamp,
    this.resolvedTimezoneName,
    this.resolvedTimezoneOffsetMinutes,
    this.resolvedConvertedAmount,
    this.resolvedExchangeRateScaled,
  });

  QuarantinedTransaction copyWith({
    String? id,
    String? legacyTransactionId,
    String? walletId,
    String? journalId,
    String? categoryId,
    TransactionType? type,
    int? amount,
    String? originalCurrencyCode,
    String? description,
    String? rawInputText,
    String? quarantineReason,
    DateTime? quarantinedAt,
    QuarantineStatus? status,
    String? resolvedTransactionId,
    String? resolvedBy,
    DateTime? resolvedAt,
    DateTime? resolvedTimestamp,
    String? resolvedTimezoneName,
    int? resolvedTimezoneOffsetMinutes,
    int? resolvedConvertedAmount,
    int? resolvedExchangeRateScaled,
  }) {
    return QuarantinedTransaction(
      id: id ?? this.id,
      legacyTransactionId: legacyTransactionId ?? this.legacyTransactionId,
      walletId: walletId ?? this.walletId,
      journalId: journalId ?? this.journalId,
      categoryId: categoryId ?? this.categoryId,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      originalCurrencyCode: originalCurrencyCode ?? this.originalCurrencyCode,
      description: description ?? this.description,
      rawInputText: rawInputText ?? this.rawInputText,
      quarantineReason: quarantineReason ?? this.quarantineReason,
      quarantinedAt: quarantinedAt ?? this.quarantinedAt,
      status: status ?? this.status,
      resolvedTransactionId: resolvedTransactionId ?? this.resolvedTransactionId,
      resolvedBy: resolvedBy ?? this.resolvedBy,
      resolvedAt: resolvedAt ?? this.resolvedAt,
      resolvedTimestamp: resolvedTimestamp ?? this.resolvedTimestamp,
      resolvedTimezoneName: resolvedTimezoneName ?? this.resolvedTimezoneName,
      resolvedTimezoneOffsetMinutes: resolvedTimezoneOffsetMinutes ?? this.resolvedTimezoneOffsetMinutes,
      resolvedConvertedAmount: resolvedConvertedAmount ?? this.resolvedConvertedAmount,
      resolvedExchangeRateScaled: resolvedExchangeRateScaled ?? this.resolvedExchangeRateScaled,
    );
  }
}
