import 'package:flutter/material.dart';
import '../../core/models/journal_context.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';

class JournalManagementScreen extends StatelessWidget {
  final RinariState state;

  const JournalManagementScreen({super.key, required this.state});

  void _showAddJournalDialog(BuildContext context) {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Buat Jurnal Konteks Baru', style: RinariTypography.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Jurnal',
                hintText: 'Misal: Usaha Kopi, Liburan Jepang',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: descController,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Singkat',
                hintText: 'Tujuan pemisahan catatan ini...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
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
                  SnackBar(content: Text('Jurnal "$name" berhasil dibuat')),
                );
              }
            },
            child: const Text('Buat Jurnal'),
          ),
        ],
      ),
    ).then((_) {
      nameController.dispose();
      descController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Konteks Jurnal'),
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              Text(
                'Pemisahan Konteks Keuangan',
                style: RinariTypography.titleMedium.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Gunakan jurnal berbeda untuk memisahkan pengeluaran pribadi dari usaha freelance atau rencana liburan.',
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
                        content: Text('Jurnal aktif beralih ke "${journal.name}"'),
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
                                        'AKTIF',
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
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => _showAddJournalDialog(context),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buat Jurnal Baru'),
              ),
            ],
          );
        },
      ),
    );
  }
}
