import '../../models/journal_context.dart';

abstract class JournalRepository {
  /// Mengambil semua konteks jurnal dengan opsi menyertakan yang diarsipkan
  Future<List<JournalContext>> getAllJournals({bool includeArchived = false});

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

  /// Mengarsipkan jurnal (is_archived = 1, archived_at = now)
  Future<void> archiveJournal(String id);

  /// Membatalkan arsip jurnal (is_archived = 0, archived_at = null)
  Future<void> unarchiveJournal(String id);

  /// Menetapkan satu jurnal sebagai default (dan mereset default pada jurnal lain)
  Future<void> setDefaultJournal(String id);

  /// Reactive stream untuk memantau perubahan jurnal secara real-time
  Stream<List<JournalContext>> watchJournals({bool includeArchived = false});
}
