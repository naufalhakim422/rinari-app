import 'package:drift/drift.dart';
import '../../database/rinari_database.dart';
import '../../models/category_item.dart';
import 'icon_codec.dart';

class CategoryMapper {
  static TransactionType mapTypeToDomain(String dbType) {
    switch (dbType.toUpperCase()) {
      case 'INCOME':
        return TransactionType.income;
      case 'EXPENSE':
        return TransactionType.expense;
      case 'NOTE':
        return TransactionType.note;
      default:
        return TransactionType.expense;
    }
  }

  static String mapTypeToDb(TransactionType domainType) {
    switch (domainType) {
      case TransactionType.income:
        return 'INCOME';
      case TransactionType.expense:
        return 'EXPENSE';
      case TransactionType.note:
        return 'NOTE';
    }
  }

  static CategoryItem toDomain(CategoryEntry entry) {
    return CategoryItem(
      id: entry.id,
      journalId: entry.journalId,
      name: entry.name,
      icon: IconCodec.decode(entry.iconCode),
      type: mapTypeToDomain(entry.type),
    );
  }

  static CategoryEntriesCompanion toCompanion(
    CategoryItem domain, {
    int? colorValue,
    bool isDefault = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    final nowMs = DateTime.now().toUtc().millisecondsSinceEpoch;
    final createdMs = createdAt?.toUtc().millisecondsSinceEpoch ?? nowMs;
    final updatedMs = updatedAt?.toUtc().millisecondsSinceEpoch ?? createdMs;

    return CategoryEntriesCompanion(
      id: Value(domain.id),
      journalId: Value(domain.journalId),
      name: Value(domain.name),
      type: Value(mapTypeToDb(domain.type)),
      iconCode: Value(IconCodec.encode(domain.icon)),
      colorValue: Value(colorValue ?? 4282548848),
      isDefault: Value(isDefault ? 1 : 0),
      createdAt: Value(createdMs),
      updatedAt: Value(updatedMs),
    );
  }
}
