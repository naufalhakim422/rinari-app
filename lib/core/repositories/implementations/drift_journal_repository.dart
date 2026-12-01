import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/journal_context.dart';
import '../interfaces/journal_repository.dart';
import '../mappers/icon_codec.dart';
import '../mappers/journal_mapper.dart';

class DriftJournalRepository implements JournalRepository {
  final RinariDatabase db;

  DriftJournalRepository(this.db);

  @override
  Future<List<JournalContext>> getAllJournals({bool includeArchived = false}) async {
    final query = db.select(db.journalContextEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isDefault, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(0));
    }
    final rows = await query.get();
    return rows.map(JournalMapper.toDomain).toList();
  }

  @override
  Future<JournalContext?> getJournalById(String id) async {
    final query = db.select(db.journalContextEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row != null ? JournalMapper.toDomain(row) : null;
  }

  @override
  Future<JournalContext?> getDefaultJournal() async {
    final query = db.select(db.journalContextEntries)..where((t) => t.isDefault.equals(1));
    final row = await query.getSingleOrNull();
    return row != null ? JournalMapper.toDomain(row) : null;
  }

  @override
  Future<void> createJournal(
    JournalContext journal, {
    int? colorValue,
    String? iconCode,
  }) async {
    final companion = JournalMapper.toCompanion(
      journal,
      colorValue: colorValue,
    );
    await db.transaction(() async {
      if (journal.isDefault) {
        final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
        await (db.update(db.journalContextEntries)..where((t) => t.isDefault.equals(1))).write(
          JournalContextEntriesCompanion(
            isDefault: const Value(0),
            updatedAt: Value(nowMs),
          ),
        );
      }
      await db.into(db.journalContextEntries).insert(companion);
      await db.seedDefaultCategoriesForJournal(journal.id);
    });
  }

  @override
  Future<void> updateJournal(JournalContext journal) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.journalContextEntries)..where((t) => t.id.equals(journal.id))).write(
      JournalContextEntriesCompanion(
        name: Value(journal.name),
        description: Value(journal.description),
        iconCode: Value(IconCodec.encode(journal.icon)),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> setDefaultJournal(String id) async {
    await db.transaction(() async {
      final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
      // 1. Reset seluruh default aktif menjadi 0
      await (db.update(db.journalContextEntries)..where((t) => t.isDefault.equals(1))).write(
        JournalContextEntriesCompanion(
          isDefault: const Value(0),
          updatedAt: Value(nowMs),
        ),
      );
      // 2. Tetapkan jurnal sasaran menjadi 1
      await (db.update(db.journalContextEntries)..where((t) => t.id.equals(id))).write(
        JournalContextEntriesCompanion(
          isDefault: const Value(1),
          updatedAt: Value(nowMs),
        ),
      );
    });
  }

  @override
  Future<void> archiveJournal(String id) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.journalContextEntries)..where((t) => t.id.equals(id))).write(
      JournalContextEntriesCompanion(
        isArchived: const Value(1),
        archivedAt: Value(nowMs),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Future<void> unarchiveJournal(String id) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await db.transaction(() async {
      await (db.update(db.journalContextEntries)..where((t) => t.id.equals(id))).write(
        JournalContextEntriesCompanion(
          isArchived: const Value(0),
          archivedAt: const Value(null),
          updatedAt: Value(nowMs),
        ),
      );
      await db.seedDefaultCategoriesForJournal(id, epochMs: nowMs);
    });
  }

  @override
  Stream<List<JournalContext>> watchJournals({bool includeArchived = false}) {
    final query = db.select(db.journalContextEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isDefault, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);
    if (!includeArchived) {
      query.where((t) => t.isArchived.equals(0));
    }
    return query.watch().map((rows) => rows.map(JournalMapper.toDomain).toList());
  }
}
