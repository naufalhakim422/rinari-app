class AuditEvent {
  final String id;
  final String entityType;
  final String entityId;
  final String action;
  final String? transactionId;
  final String? walletId;
  final String? journalId;
  final String? quarantineId;
  final String? categoryId;
  final String? exchangeRateId;
  final String payloadJson;
  final DateTime createdAt;

  const AuditEvent({
    required this.id,
    required this.entityType,
    required this.entityId,
    required this.action,
    this.transactionId,
    this.walletId,
    this.journalId,
    this.quarantineId,
    this.categoryId,
    this.exchangeRateId,
    required this.payloadJson,
    required this.createdAt,
  });

  AuditEvent copyWith({
    String? id,
    String? entityType,
    String? entityId,
    String? action,
    String? transactionId,
    String? walletId,
    String? journalId,
    String? quarantineId,
    String? categoryId,
    String? exchangeRateId,
    String? payloadJson,
    DateTime? createdAt,
  }) {
    return AuditEvent(
      id: id ?? this.id,
      entityType: entityType ?? this.entityType,
      entityId: entityId ?? this.entityId,
      action: action ?? this.action,
      transactionId: transactionId ?? this.transactionId,
      walletId: walletId ?? this.walletId,
      journalId: journalId ?? this.journalId,
      quarantineId: quarantineId ?? this.quarantineId,
      categoryId: categoryId ?? this.categoryId,
      exchangeRateId: exchangeRateId ?? this.exchangeRateId,
      payloadJson: payloadJson ?? this.payloadJson,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
