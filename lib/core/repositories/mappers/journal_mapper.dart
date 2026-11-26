import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/journal_context.dart';
import 'icon_codec.dart';

class JournalMapper {
  static JournalContext toDomain(JournalContextEntry entry) {
    return JournalContext(
      id: entry.id,
      name: entry.name,
      description: entry.description,
      icon: IconCodec.decode(entry.iconCode),
      isDefault: entry.isDefault == 1,
      isArchived: entry.isArchived == 1,
      archivedAt: entry.archivedAt != null
          ? DateTime.fromMillisecondsSinceEpoch(entry.archivedAt!, isUtc: true)
          : null,
    );
  }

  static JournalContextEntriesCompanion toCompanion(
    JournalContext domain, {
    int? colorValue,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? archivedAt,
  }) {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final createdMs = createdAt?.toUtc().millisecondsSinceEpoch ?? nowMs;
    final updatedMs = updatedAt?.toUtc().millisecondsSinceEpoch ?? createdMs;

    return JournalContextEntriesCompanion(
      id: Value(domain.id),
      name: Value(domain.name),
      description: Value(domain.description),
      iconCode: Value(IconCodec.encode(domain.icon)),
      colorValue: Value(colorValue ?? 4282548848),
      isDefault: Value(domain.isDefault ? 1 : 0),
      isArchived: Value(domain.isArchived ? 1 : 0),
      archivedAt: Value(archivedAt != null
          ? archivedAt.toUtc().millisecondsSinceEpoch
          : (domain.isArchived ? updatedMs : null)),
      createdAt: Value(createdMs),
      updatedAt: Value(updatedMs),
    );
  }
}
