import '../../models/category_item.dart';

abstract class CategoryRepository {
  /// Mengambil semua kategori dengan filter tipe dan jurnal opsional
  Future<List<CategoryItem>> getAllCategories({TransactionType? type, String? journalId});

  /// Mengambil semua kategori milik jurnal tertentu
  Future<List<CategoryItem>> getCategoriesByJournal(String journalId, {TransactionType? type});

  /// Mengambil kategori berdasarkan ID
  Future<CategoryItem?> getCategoryById(String id);

  /// Membuat kategori kustom baru
  Future<void> createCategory(
    CategoryItem category, {
    int? colorValue,
    String? iconCode,
    bool isDefault = false,
  });

  /// Memperbarui nama dan ikon kategori (tipe terkunci jika sudah terpakai transaksi)
  Future<void> updateCategory(CategoryItem category);

  /// Reactive stream untuk memantau perubahan kategori secara real-time
  Stream<List<CategoryItem>> watchCategories({TransactionType? type, String? journalId});
}
