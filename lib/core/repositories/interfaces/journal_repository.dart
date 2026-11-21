import '../../models/journal_context.dart';

abstract class JournalRepository {
  /// Mengambil semua konteks jurnal
  Future<List<JournalContext>> getAllJournals();

  /// Mengambil konteks jurnal berdasarkan ID
  Future<JournalContext?> getJournalById(String id);

  /// Mengambil konteks jurnal default utama
  Future<JournalContext?> getDefaultJournal();

  /// Membuat konteks jurnal baru
  Future<void> createJournal(
    JournalContext journal, {
    int? colorValue,
    String? iconCode,
  });

  /// Memperbarui informasi jurnal
  Future<void> updateJournal(JournalContext journal);

  /// Menetapkan satu jurnal sebagai default (dan mereset default pada jurnal lain)
  Future<void> setDefaultJournal(String id);

  /// Reactive stream untuk memantau perubahan jurnal secara real-time
  Stream<List<JournalContext>> watchJournals();
}
