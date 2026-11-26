import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/category_item.dart';
import '../interfaces/category_repository.dart';
import '../mappers/category_mapper.dart';
import '../mappers/icon_codec.dart';

class DriftCategoryRepository implements CategoryRepository {
  final RinariDatabase db;

  DriftCategoryRepository(this.db);

  @override
  Future<List<CategoryItem>> getAllCategories({TransactionType? type, String? journalId}) async {
    final query = db.select(db.categoryEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isDefault, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);

    if (type != null) {
      query.where((t) => t.type.equals(CategoryMapper.mapTypeToDb(type)));
    }
    if (journalId != null) {
      query.where((t) => t.journalId.equals(journalId));
    }

    final rows = await query.get();
    return rows.map(CategoryMapper.toDomain).toList();
  }

  @override
  Future<List<CategoryItem>> getCategoriesByJournal(String journalId, {TransactionType? type}) async {
    return getAllCategories(type: type, journalId: journalId);
  }

  @override
  Future<CategoryItem?> getCategoryById(String id) async {
    final query = db.select(db.categoryEntries)..where((t) => t.id.equals(id));
    final row = await query.getSingleOrNull();
    return row != null ? CategoryMapper.toDomain(row) : null;
  }

  @override
  Future<void> createCategory(
    CategoryItem category, {
    int? colorValue,
    String? iconCode,
    bool isDefault = false,
  }) async {
    final companion = CategoryMapper.toCompanion(
      category,
      colorValue: colorValue,
      isDefault: isDefault,
    );
    await db.into(db.categoryEntries).insert(companion);
  }

  @override
  Future<void> updateCategory(CategoryItem category) async {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    await (db.update(db.categoryEntries)..where((t) => t.id.equals(category.id))).write(
      CategoryEntriesCompanion(
        name: Value(category.name),
        type: Value(CategoryMapper.mapTypeToDb(category.type)),
        iconCode: Value(IconCodec.encode(category.icon)),
        updatedAt: Value(nowMs),
      ),
    );
  }

  @override
  Stream<List<CategoryItem>> watchCategories({TransactionType? type, String? journalId}) {
    final query = db.select(db.categoryEntries)
      ..orderBy([
        (t) => OrderingTerm(expression: t.isDefault, mode: OrderingMode.desc),
        (t) => OrderingTerm(expression: t.name, mode: OrderingMode.asc),
      ]);

    if (type != null) {
      query.where((t) => t.type.equals(CategoryMapper.mapTypeToDb(type)));
    }
    if (journalId != null) {
      query.where((t) => t.journalId.equals(journalId));
    }

    return query.watch().map((rows) => rows.map(CategoryMapper.toDomain).toList());
  }
}
