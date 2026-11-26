import 'package:flutter/material.dart';
import '../../core/models/journal_context.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../l10n/app_localizations.dart';

class JournalManagementScreen extends StatelessWidget {
  final RinariState state;

  const JournalManagementScreen({super.key, required this.state});

  void _showAddJournalDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l10n?.createJournalDialogTitle ?? 'Buat Jurnal Konteks Baru', style: RinariTypography.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                labelText: l10n?.journalNameLabel ?? 'Nama Jurnal',
                hintText: l10n?.journalNameHint ?? 'Misal: Usaha Kopi, Liburan Jepang',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              decoration: InputDecoration(
                labelText: l10n?.journalDescLabel ?? 'Deskripsi Singkat',
                hintText: l10n?.journalDescHint ?? 'Tujuan pemisahan catatan ini...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.cancel ?? 'Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                final newJ = JournalContext(
                  id: 'j_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  description: descController.text.trim(),
                  icon: Icons.book_outlined,
                );
                state.addJournal(newJ);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n?.journalCreatedSuccess(name) ?? 'Jurnal "$name" berhasil dibuat')),
                );
              }
            },
            child: Text(l10n?.createJournalSubmit ?? 'Buat Jurnal'),
          ),
        ],
      ),
    ).then((_) {
      nameController.dispose();
      descController.dispose();
    });
  }

  void _showRenameJournalDialog(BuildContext context, JournalContext journal) {
    final l10n = AppLocalizations.of(context);
    final nameController = TextEditingController(text: journal.name);
    final descController = TextEditingController(text: journal.description);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l10n?.renameJournalTitle ?? 'Ubah Nama Jurnal', style: RinariTypography.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: l10n?.journalNameLabel ?? 'Nama Jurnal'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              decoration: InputDecoration(labelText: l10n?.journalDescLabel ?? 'Deskripsi Singkat'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.cancel ?? 'Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isNotEmpty) {
                state.renameJournal(journal.id, name, description: descController.text.trim());
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n?.journalRenamedSuccess(name) ?? 'Jurnal diubah menjadi "$name"')),
                );
              }
            },
            child: Text(l10n?.save ?? 'Simpan'),
          ),
        ],
      ),
    ).then((_) {
      nameController.dispose();
      descController.dispose();
    });
  }

  void _showArchiveJournalDialog(BuildContext context, JournalContext journal) {
    final l10n = AppLocalizations.of(context);
    if (journal.isDefault) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n?.cannotArchiveDefaultJournal ?? 'Jurnal utama tidak dapat diarsipkan.')),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l10n?.archiveJournalTitle ?? 'Arsipkan Jurnal?', style: RinariTypography.titleMedium),
        content: Text(
          l10n?.archiveJournalMessage(journal.name) ??
              'Jurnal "${journal.name}" akan diarsipkan dan disembunyikan dari daftar aktif. Seluruh data transaksi dan dompet historis tetap aman.',
          style: RinariTypography.bodyMediumOf(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.cancel ?? 'Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: RinariColors.expense),
            onPressed: () {
              state.archiveJournal(journal.id);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n?.journalArchivedSuccess(journal.name) ?? 'Jurnal "${journal.name}" berhasil diarsipkan')),
              );
            },
            child: Text(l10n?.archiveJournalOption ?? 'Arsipkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.journalContextTitle ?? 'Konteks Jurnal'),
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              Text(
                l10n?.financialContextSeparation ?? 'Pemisahan Konteks Keuangan',
                style: RinariTypography.titleMedium.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                l10n?.journalSubtitle ?? 'Gunakan jurnal berbeda untuk memisahkan pengeluaran pribadi dari usaha freelance atau rencana liburan.',
                style: RinariTypography.bodyMedium,
              ),
              const SizedBox(height: 16),

              ...state.journals.map((journal) {
                final isActive = journal.id == state.activeJournalId;

                return InkWell(
                  onTap: () {
                    state.setActiveJournal(journal.id);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n?.journalSwitchedSuccess(journal.name) ?? 'Jurnal aktif beralih ke "${journal.name}"'),
                        duration: const Duration(seconds: 1),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isActive
                          ? (Theme.of(context).brightness == Brightness.dark
                              ? RinariColors.emerald.withOpacity(0.15)
                              : RinariColors.brandPrimaryLight)
                          : RinariColors.surfaceOf(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isActive
                            ? (Theme.of(context).brightness == Brightness.dark
                                ? RinariColors.emerald
                                : RinariColors.brandPrimary)
                            : RinariColors.borderOf(context),
                        width: isActive ? 1.5 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          journal.icon,
                          color: isActive
                              ? (Theme.of(context).brightness == Brightness.dark
                                  ? RinariColors.emerald
                                  : RinariColors.brandPrimary)
                              : RinariColors.textSecondaryOf(context),
                          size: 24,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    journal.name,
                                    style: RinariTypography.titleMediumOf(context).copyWith(
                                      fontSize: 15,
                                      fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                  if (isActive) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context).brightness == Brightness.dark
                                            ? RinariColors.emerald
                                            : RinariColors.brandPrimary,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        l10n?.activeBadge ?? 'AKTIF',
                                        style: TextStyle(
                                          color: Theme.of(context).brightness == Brightness.dark
                                              ? RinariColors.darkBackground
                                              : Colors.white,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                journal.description,
                                style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Radio<String>(
                          value: journal.id,
                          groupValue: state.activeJournalId,
                          activeColor: Theme.of(context).brightness == Brightness.dark
                              ? RinariColors.emerald
                              : RinariColors.brandPrimary,
                          onChanged: (val) {
                            if (val != null) state.setActiveJournal(val);
                          },
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(Icons.more_vert, size: 20, color: RinariColors.textSecondaryOf(context)),
                          tooltip: l10n?.journalOptionsTooltip ?? 'Opsi Jurnal',
                          onSelected: (val) {
                            if (val == 'rename') {
                              _showRenameJournalDialog(context, journal);
                            } else if (val == 'archive') {
                              _showArchiveJournalDialog(context, journal);
                            }
                          },
                          itemBuilder: (ctx) => [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text(l10n?.renameAndDesc ?? 'Ubah Nama & Deskripsi'),
                            ),
                            if (!journal.isDefault)
                              PopupMenuItem(
                                value: 'archive',
                                child: Text(l10n?.archiveJournalOption ?? 'Arsipkan Jurnal', style: const TextStyle(color: RinariColors.expense)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _showAddJournalDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n?.createJournal ?? 'Buat Jurnal Baru'),
              ),

              // Daftar Jurnal Diarsipkan (Jika Ada)
              if (state.archivedJournals.isNotEmpty) ...[
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 12),
                Text(
                  l10n?.archivedJournalsSection(state.archivedJournals.length) ?? 'Jurnal Diarsipkan (${state.archivedJournals.length})',
                  style: RinariTypography.titleMediumOf(context).copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: RinariColors.textSecondaryOf(context),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  l10n?.archivedJournalsSubtitle ?? 'Jurnal yang diarsipkan disembunyikan dari pilihan aktif. Data historis transaksi dan dompetnya tetap aman dan utuh.',
                  style: RinariTypography.captionOf(context),
                ),
                const SizedBox(height: 12),
                ...state.archivedJournals.map((archived) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: RinariColors.surfaceOf(context).withOpacity(0.6),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: RinariColors.borderOf(context)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          archived.icon,
                          color: RinariColors.textSecondaryOf(context),
                          size: 22,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      archived.name,
                                      style: RinariTypography.titleMediumOf(context).copyWith(
                                        fontSize: 14,
                                        color: RinariColors.textSecondaryOf(context),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: RinariColors.surfaceVariantOf(context),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: RinariColors.borderOf(context)),
                                    ),
                                    child: Text(
                                      l10n?.journalBadgeArchived ?? 'DIARSIPKAN',
                                      style: TextStyle(
                                        color: RinariColors.textSecondaryOf(context),
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (archived.description.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  archived.description,
                                  style: RinariTypography.captionOf(context),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton.icon(
                          onPressed: () {
                            state.unarchiveJournal(archived.id);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l10n?.unarchiveSuccess(archived.name) ?? 'Jurnal "${archived.name}" telah diaktifkan kembali')),
                            );
                          },
                          icon: const Icon(Icons.unarchive_outlined, size: 16),
                          label: Text(l10n?.unarchive ?? 'Aktifkan'),
                          style: TextButton.styleFrom(
                            foregroundColor: Theme.of(context).brightness == Brightness.dark
                                ? RinariColors.emerald
                                : RinariColors.brandPrimary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ],
          );
        },
      ),
    );
  }
}
