import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/audit_event.dart';
import '../interfaces/audit_repository.dart';
import '../mappers/audit_mapper.dart';

class DriftAuditRepository implements AuditRepository {
  final RinariDatabase db;

  DriftAuditRepository(this.db);

  @override
  Future<List<AuditEvent>> getAuditEvents({
    String? entityType,
    String? entityId,
    int limit = 100,
  }) async {
    final query = db.select(db.auditEventEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ])
      ..limit(limit);

    if (entityType != null) {
      query.where((t) => t.entityType.equals(entityType.toUpperCase()));
    }
    if (entityId != null) {
      query.where((t) => t.entityId.equals(entityId));
    }

    final rows = await query.get();
    return rows.map(AuditMapper.toDomain).toList();
  }

  @override
  Future<AuditEvent?> getById(String id) async {
    final query = db.select(db.auditEventEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row != null ? AuditMapper.toDomain(row) : null;
  }

  @override
  Stream<List<AuditEvent>> watchAuditEvents({
    String? entityType,
    String? entityId,
    int limit = 100,
  }) {
    final query = db.select(db.auditEventEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
      ])
      ..limit(limit);

    if (entityType != null) {
      query.where((t) => t.entityType.equals(entityType.toUpperCase()));
    }
    if (entityId != null) {
      query.where((t) => t.entityId.equals(entityId));
    }

    return query.watch().map((rows) => rows.map(AuditMapper.toDomain).toList());
  }
}
