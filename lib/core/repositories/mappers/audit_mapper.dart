import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/audit_event.dart';

class AuditMapper {
  static AuditEvent toDomain(AuditEventEntry entry) {
    return AuditEvent(
      id: entry.id,
      entityType: entry.entityType,
      entityId: entry.entityId,
      action: entry.action,
      transactionId: entry.transactionId,
      walletId: entry.walletId,
      journalId: entry.journalId,
      quarantineId: entry.quarantineId,
      categoryId: entry.categoryId,
      exchangeRateId: entry.exchangeRateId,
      payloadJson: entry.payloadJson,
      createdAt: DateTime.fromMillisecondsSinceEpoch(entry.createdAt, isUtc: true),
    );
  }

  static AuditEventEntriesCompanion toCompanion(AuditEvent domain) {
    return AuditEventEntriesCompanion(
      id: Value(domain.id),
      entityType: Value(domain.entityType),
      entityId: Value(domain.entityId),
      action: Value(domain.action),
      transactionId: Value(domain.transactionId),
      walletId: Value(domain.walletId),
      journalId: Value(domain.journalId),
      quarantineId: Value(domain.quarantineId),
      categoryId: Value(domain.categoryId),
      exchangeRateId: Value(domain.exchangeRateId),
      payloadJson: Value(domain.payloadJson),
      createdAt: Value(domain.createdAt.toUtc().millisecondsSinceEpoch),
    );
  }
}
