import 'package:flutter/material.dart';
import '../../core/models/journal_context.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/security_sanitizer.dart';
import '../../l10n/app_localizations.dart';

class JournalManagementScreen extends StatefulWidget {
  final RinariState state;

  const JournalManagementScreen({super.key, required this.state});

  @override
  State<JournalManagementScreen> createState() => _JournalManagementScreenState();
}

class _JournalManagementScreenState extends State<JournalManagementScreen> {
  final Set<String> _unarchivingIds = <String>{};

  RinariState get state => widget.state;

  Future<void> _showAddJournalDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final createdName = await showDialog<String>(
      context: context,
      builder: (_) => _AddJournalDialog(state: state),
    );

    if (createdName != null && context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n?.journalCreatedSuccess(createdName) ?? 'Jurnal "$createdName" berhasil dibuat',
          ),
        ),
      );
    }
  }

  Future<void> _showRenameJournalDialog(BuildContext context, JournalContext journal) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    final renamedName = await showDialog<String>(
      context: context,
      builder: (_) => _RenameJournalDialog(state: state, journal: journal),
    );

    if (renamedName != null && context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n?.journalRenamedSuccess(renamedName) ?? 'Jurnal diubah menjadi "$renamedName"',
          ),
        ),
      );
    }
  }

  Future<void> _showArchiveJournalDialog(BuildContext context, JournalContext journal) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (journal.isDefault) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n?.cannotArchiveDefaultJournal ?? 'Jurnal utama tidak dapat diarsipkan.')),
      );
      return;
    }

    final archived = await showDialog<bool>(
      context: context,
      builder: (_) => _ArchiveJournalDialog(state: state, journal: journal),
    );

    if (archived == true && context.mounted) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n?.journalArchivedSuccess(journal.name) ?? 'Jurnal "${journal.name}" berhasil diarsipkan',
          ),
        ),
      );
    }
  }

  Future<void> _handleUnarchive(BuildContext context, JournalContext archived) async {
    if (_unarchivingIds.contains(archived.id)) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);

    setState(() {
      _unarchivingIds.add(archived.id);
    });

    try {
      await state.unarchiveJournal(archived.id);
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n?.unarchiveSuccess(archived.name) ?? 'Jurnal "${archived.name}" telah diaktifkan kembali',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          backgroundColor: RinariColors.expense,
          content: Text('Gagal mengaktifkan kembali jurnal: ${SecuritySanitizer.sanitizeUiError(e)}'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _unarchivingIds.remove(archived.id);
        });
      }
    }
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
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: Text(
                                      journal.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: RinariTypography.titleMediumOf(context).copyWith(
                                        fontSize: 15,
                                        fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                                      ),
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
                              if (journal.description.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  journal.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                                ),
                              ],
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
                                  const SizedBox(width: 8),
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
                        Builder(
                          builder: (context) {
                            final isUnarchiving = _unarchivingIds.contains(archived.id);
                            return TextButton.icon(
                              onPressed: isUnarchiving ? null : () => _handleUnarchive(context, archived),
                              icon: isUnarchiving
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.unarchive_outlined, size: 16),
                              label: Text(l10n?.unarchive ?? 'Aktifkan'),
                              style: TextButton.styleFrom(
                                foregroundColor: Theme.of(context).brightness == Brightness.dark
                                    ? RinariColors.emerald
                                    : RinariColors.brandPrimary,
                              ),
                            );
                          },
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

class _AddJournalDialog extends StatefulWidget {
  final RinariState state;

  const _AddJournalDialog({required this.state});

  @override
  State<_AddJournalDialog> createState() => _AddJournalDialogState();
}

class _AddJournalDialogState extends State<_AddJournalDialog> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorMessage = 'Nama jurnal tidak boleh kosong';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final newJ = JournalContext(
      id: 'j_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      description: _descController.text.trim(),
      icon: Icons.book_outlined,
    );

    try {
      await widget.state.createJournal(newJ);
      if (!mounted) return;
      Navigator.of(context).pop(name);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal menyimpan jurnal: ${SecuritySanitizer.sanitizeUiError(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n?.createJournalDialogTitle ?? 'Buat Jurnal Konteks Baru',
          style: RinariTypography.titleMedium,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                enabled: !_isSaving,
                decoration: InputDecoration(
                  labelText: l10n?.journalNameLabel ?? 'Nama Jurnal',
                  hintText: l10n?.journalNameHint ?? 'Misal: Usaha Kopi, Liburan Jepang',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descController,
                enabled: !_isSaving,
                decoration: InputDecoration(
                  labelText: l10n?.journalDescLabel ?? 'Deskripsi Singkat',
                  hintText: l10n?.journalDescHint ?? 'Tujuan pemisahan catatan ini...',
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: RinariTypography.captionOf(context).copyWith(
                    color: RinariColors.expense,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: Text(
              l10n?.cancel ?? 'Batal',
              style: TextStyle(color: RinariColors.textSecondaryOf(context)),
            ),
          ),
          ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n?.createJournalSubmit ?? 'Buat Jurnal'),
          ),
        ],
      ),
    );
  }
}

class _RenameJournalDialog extends StatefulWidget {
  final RinariState state;
  final JournalContext journal;

  const _RenameJournalDialog({
    required this.state,
    required this.journal,
  });

  @override
  State<_RenameJournalDialog> createState() => _RenameJournalDialogState();
}

class _RenameJournalDialogState extends State<_RenameJournalDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.journal.name);
    _descController = TextEditingController(text: widget.journal.description);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() {
        _errorMessage = 'Nama jurnal tidak boleh kosong';
      });
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.state.renameJournal(
        widget.journal.id,
        name,
        description: _descController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(name);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal mengubah nama jurnal: ${SecuritySanitizer.sanitizeUiError(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n?.renameJournalTitle ?? 'Ubah Nama Jurnal',
          style: RinariTypography.titleMedium,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _nameController,
                enabled: !_isSaving,
                decoration: InputDecoration(
                  labelText: l10n?.journalNameLabel ?? 'Nama Jurnal',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descController,
                enabled: !_isSaving,
                decoration: InputDecoration(
                  labelText: l10n?.journalDescLabel ?? 'Deskripsi Singkat',
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: RinariTypography.captionOf(context).copyWith(
                    color: RinariColors.expense,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
            child: Text(
              l10n?.cancel ?? 'Batal',
              style: TextStyle(color: RinariColors.textSecondaryOf(context)),
            ),
          ),
          ElevatedButton(
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n?.save ?? 'Simpan'),
          ),
        ],
      ),
    );
  }
}

class _ArchiveJournalDialog extends StatefulWidget {
  final RinariState state;
  final JournalContext journal;

  const _ArchiveJournalDialog({
    required this.state,
    required this.journal,
  });

  @override
  State<_ArchiveJournalDialog> createState() => _ArchiveJournalDialogState();
}

class _ArchiveJournalDialogState extends State<_ArchiveJournalDialog> {
  bool _isSaving = false;
  String? _errorMessage;

  Future<void> _submit() async {
    if (_isSaving) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      await widget.state.archiveJournal(widget.journal.id);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMessage = 'Gagal mengarsipkan jurnal: ${SecuritySanitizer.sanitizeUiError(e)}';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: !_isSaving,
      child: AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          l10n?.archiveJournalTitle ?? 'Arsipkan Jurnal?',
          style: RinariTypography.titleMedium,
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n?.archiveJournalMessage(widget.journal.name) ??
                    'Jurnal "${widget.journal.name}" akan diarsipkan dan disembunyikan dari daftar aktif. Seluruh data transaksi dan dompet historis tetap aman.',
                style: RinariTypography.bodyMediumOf(context),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: RinariTypography.captionOf(context).copyWith(
                    color: RinariColors.expense,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
            child: Text(
              l10n?.cancel ?? 'Batal',
              style: TextStyle(color: RinariColors.textSecondaryOf(context)),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: RinariColors.expense),
            onPressed: _isSaving ? null : _submit,
            child: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : Text(l10n?.archiveJournalOption ?? 'Arsipkan'),
          ),
        ],
      ),
    );
  }
}
