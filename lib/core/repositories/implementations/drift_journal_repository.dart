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
  Future<List<JournalContext>> getAllJournals() async {
    final query = db.select(db.journalContextEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isDefault, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);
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
    await db.into(db.journalContextEntries).insert(companion);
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
  Stream<List<JournalContext>> watchJournals() {
    final query = db.select(db.journalContextEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isDefault, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);
    return query.watch().map((rows) => rows.map(JournalMapper.toDomain).toList());
  }
}
