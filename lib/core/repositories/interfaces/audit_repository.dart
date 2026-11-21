import '../../models/audit_event.dart';

abstract class AuditRepository {
  /// Mengambil log audit berdasarkan tipe entitas atau ID entitas spesifik
  Future<List<AuditEvent>> getAuditEvents({
    String? entityType,
    String? entityId,
    int limit = 100,
  });

  /// Mengambil satu rekaman event audit berdasarkan ID
  Future<AuditEvent?> getById(String id);

  /// Reactive stream untuk memantau append audit ledger secara real-time
  Stream<List<AuditEvent>> watchAuditEvents({
    String? entityType,
    String? entityId,
    int limit = 100,
  });
}
