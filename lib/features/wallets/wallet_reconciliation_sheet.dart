import 'package:flutter/material.dart';
import '../../core/models/journal_context.dart';
import '../../core/models/wallet.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../l10n/app_localizations.dart';

enum ReconciliationMode { singleOwner, split }

class WalletReconciliationSheet extends StatefulWidget {
  final Wallet wallet;
  final RinariState state;

  const WalletReconciliationSheet({
    super.key,
    required this.wallet,
    required this.state,
  });

  @override
  State<WalletReconciliationSheet> createState() => _WalletReconciliationSheetState();
}

class _WalletReconciliationSheetState extends State<WalletReconciliationSheet> {
  ReconciliationMode _mode = ReconciliationMode.singleOwner;
  late String _selectedOwnerJournalId;
  final Map<String, TextEditingController> _splitControllers = {};

  List<JournalContext> get _relevantJournals {
    final active = widget.state.journals;
    final txJournalIds = widget.state.transactions
        .where((t) => t.walletId == widget.wallet.id)
        .map((t) => t.journalId)
        .toSet();
    final extraArchived = widget.state.allJournalsWithArchived
        .where((j) => j.isArchived && txJournalIds.contains(j.id) && !active.any((a) => a.id == j.id));
    return [...active, ...extraArchived];
  }

  @override
  void initState() {
    super.initState();
    final journals = _relevantJournals;
    _selectedOwnerJournalId = journals.any((j) => j.id == widget.wallet.journalId)
        ? widget.wallet.journalId
        : (journals.isNotEmpty ? journals.first.id : widget.wallet.journalId);

    // Siapkan controller input alokasi untuk setiap jurnal terkait (aktif maupun arsip bertransaksi)
    final totalInitialInt = widget.wallet.balance.round();
    for (int i = 0; i < journals.length; i++) {
      final j = journals[i];
      // Default: jurnal pemilik asli memegang seluruh saldo sebelum diedit
      final defaultAlloc = (j.id == widget.wallet.journalId) ? totalInitialInt : 0;
      _splitControllers[j.id] = TextEditingController(text: defaultAlloc > 0 ? defaultAlloc.toString() : '0');
    }
  }

  @override
  void dispose() {
    for (final controller in _splitControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int get _historicalTotalInitial => widget.wallet.balance.round();

  bool get _hasNegativeAllocation {
    for (final controller in _splitControllers.values) {
      final text = controller.text.trim();
      if (text.startsWith('-')) return true;
      final parsed = int.tryParse(text.replaceAll('.', '').replaceAll(',', ''));
      if (parsed != null && parsed < 0) return true;
    }
    return false;
  }

  int _calculateCurrentSplitTotal() {
    if (_hasNegativeAllocation) return -1;
    int total = 0;
    for (final controller in _splitControllers.values) {
      final raw = controller.text.trim();
      final parsed = int.tryParse(raw.replaceAll('.', '').replaceAll(',', '')) ?? 0;
      if (parsed < 0) return -1;
      total += parsed;
    }
    return total;
  }

  bool get _isAllocationValid {
    if (_mode == ReconciliationMode.singleOwner) {
      return _selectedOwnerJournalId.isNotEmpty;
    }
    if (_hasNegativeAllocation) return false;
    for (final controller in _splitControllers.values) {
      final raw = controller.text.trim();
      if (raw.isEmpty) return false;
      final parsed = int.tryParse(raw.replaceAll('.', '').replaceAll(',', ''));
      if (parsed == null || parsed < 0) return false;
    }
    return _calculateCurrentSplitTotal() == _historicalTotalInitial;
  }

  Map<String, int> _buildAllocations() {
    final Map<String, int> allocations = {};
    final journals = _relevantJournals;
    if (_mode == ReconciliationMode.singleOwner) {
      for (final j in journals) {
        allocations[j.id] = (j.id == _selectedOwnerJournalId) ? _historicalTotalInitial : 0;
      }
    } else {
      for (final entry in _splitControllers.entries) {
        final raw = entry.value.text.trim();
        final amount = int.tryParse(raw.replaceAll('.', '').replaceAll(',', '')) ?? 0;
        if (amount < 0) {
          throw ArgumentError('Alokasi tidak boleh bernilai negatif.');
        }
        allocations[entry.key] = amount;
      }
    }
    return allocations;
  }

  void _confirmAndSave() {
    final allocations = _buildAllocations();
    final journals = _relevantJournals;
    final l10n = AppLocalizations.of(context);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(ctx),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l10n?.reconConfirmDialogTitle ?? 'Konfirmasi Rekonsiliasi Dompet', style: RinariTypography.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.reconConfirmDialogMessage(widget.wallet.name) ??
                  'Anda akan menyelesaikan rekonsiliasi untuk dompet "${widget.wallet.name}" dengan alokasi saldo awal:',
              style: RinariTypography.bodyMediumOf(ctx),
            ),
            const SizedBox(height: 12),
            ...allocations.entries.where((e) => e.value > 0 || _mode == ReconciliationMode.singleOwner).map((e) {
              final jMatches = journals.where((j) => j.id == e.key);
              final jName = jMatches.isNotEmpty ? jMatches.first.name : e.key;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(jName, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text(CurrencyFormatter.format(e.value, currency: widget.wallet.currency)),
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),
            Text(
              l10n?.reconConfirmDialogLockNotice ??
                  'Tindakan ini akan mengunci kepemilikan dompet dan menyelaraskan seluruh transaksi historis. Lanjutkan?',
              style: RinariTypography.bodyMediumOf(ctx).copyWith(fontSize: 12, color: RinariColors.textSecondaryOf(ctx)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppLocalizations.of(context)?.cancel ?? 'Periksa Kembali', style: TextStyle(color: RinariColors.textSecondaryOf(ctx))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx); // Tutup dialog konfirmasi
              await widget.state.reconcileWallet(
                walletId: widget.wallet.id,
                initialBalanceByJournal: allocations,
              );
              if (mounted) {
                Navigator.pop(context); // Tutup sheet rekonsiliasi
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      AppLocalizations.of(context)?.reconciliationSuccess(widget.wallet.name) ??
                          'Rekonsiliasi dompet "${widget.wallet.name}" berhasil diselesaikan.',
                    ),
                    backgroundColor: Theme.of(context).brightness == Brightness.dark
                        ? RinariColors.emerald
                        : RinariColors.brandPrimary,
                  ),
                );
              }
            },
            child: Text(AppLocalizations.of(context)?.confirmReconciliation ?? 'Konfirmasi & Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final journals = _relevantJournals;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final splitTotal = _calculateCurrentSplitTotal();
    final difference = splitTotal - _historicalTotalInitial;
    final hasNegative = _hasNegativeAllocation;

    return Container(
      decoration: BoxDecoration(
        color: RinariColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 16,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: RinariColors.borderOf(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(l10n?.reconcileWalletTitle ?? 'Rekonsiliasi Kepemilikan Dompet', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 4),
            Text(
              l10n?.reconcileWalletSubtitle ??
                  'Dompet ini memiliki riwayat lintas-jurnal dari versi sebelumnya. Tentukan alokasi saldo awal agar laporan keuangan tetap akurat dan terisolasi.',
              style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 13),
            ),
            const SizedBox(height: 16),

            // Kartu Ringkasan Dompet Ambigu
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark ? RinariColors.surfaceVariantOf(context) : const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? RinariColors.borderOf(context) : const Color(0xFFFDE68A),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(widget.wallet.icon, size: 20, color: RinariColors.warning),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.wallet.name,
                          style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: RinariColors.warning.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          l10n?.statusAmbiguousBadge ?? 'STATUS AMBIGU',
                          style: const TextStyle(color: RinariColors.warning, fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${l10n?.historicalTotal(CurrencyFormatter.format(_historicalTotalInitial, currency: widget.wallet.currency)) ?? 'Saldo Awal Historis: ${CurrencyFormatter.format(_historicalTotalInitial, currency: widget.wallet.currency)}'}',
                    style: RinariTypography.bodyMediumOf(context).copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n?.reconExcludedLiquidityNotice ??
                        'Perhatian: Saldo dompet ini sementara dikecualikan dari total likuiditas seluruh jurnal hingga rekonsiliasi selesai.',
                    style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 11, color: RinariColors.textSecondaryOf(context)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Pilihan Mode Rekonsiliasi
            Text(
              l10n?.reconSelectMethodTitle ?? 'Pilih Metode Rekonsiliasi',
              style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 14),
            ),
            const SizedBox(height: 8),

            RadioListTile<ReconciliationMode>(
              value: ReconciliationMode.singleOwner,
              groupValue: _mode,
              contentPadding: EdgeInsets.zero,
              activeColor: isDark ? RinariColors.emerald : RinariColors.brandPrimary,
              title: Text(l10n?.modeSingleTitle ?? 'Tetapkan Kepemilikan Tunggal', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(l10n?.modeSingleSubtitle ?? 'Seluruh saldo awal diberikan kepada satu jurnal pemilik utama.', style: const TextStyle(fontSize: 12)),
              onChanged: (val) {
                if (val != null) setState(() => _mode = val);
              },
            ),

            if (_mode == ReconciliationMode.singleOwner) ...[
              Padding(
                padding: const EdgeInsets.only(left: 32, bottom: 8),
                child: DropdownButtonFormField<String>(
                  value: _selectedOwnerJournalId,
                  decoration: InputDecoration(labelText: l10n?.selectOwnerJournal ?? 'Pilih Jurnal Pemilik'),
                  items: journals.map((j) {
                    final label = j.isArchived
                        ? (l10n?.archivedItemLabel(j.name) ?? '${j.name} (Diarsipkan)')
                        : j.name;
                    return DropdownMenuItem(
                      value: j.id,
                      child: Text(label),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedOwnerJournalId = val);
                  },
                ),
              ),
            ],

            RadioListTile<ReconciliationMode>(
              value: ReconciliationMode.split,
              groupValue: _mode,
              contentPadding: EdgeInsets.zero,
              activeColor: isDark ? RinariColors.emerald : RinariColors.brandPrimary,
              title: Text(l10n?.modeSplitTitle ?? 'Pisahkan Saldo ke Beberapa Jurnal', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              subtitle: Text(l10n?.modeSplitSubtitle ?? 'Bagikan nominal saldo awal secara sadar ke masing-masing jurnal terkait.', style: const TextStyle(fontSize: 12)),
              onChanged: (val) {
                if (val != null) setState(() => _mode = val);
              },
            ),

            if (_mode == ReconciliationMode.split) ...[
              Padding(
                padding: const EdgeInsets.only(left: 16, top: 4, bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...journals.map((j) {
                      final label = j.isArchived
                          ? (l10n?.archivedItemLabel(j.name) ?? '${j.name} (Diarsipkan)')
                          : j.name;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: TextField(
                          controller: _splitControllers[j.id],
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l10n?.allocateForJournal(label, widget.wallet.currency) ??
                                'Alokasi untuk $label (${widget.wallet.currency})',
                            prefixText: '${widget.wallet.currency} ',
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                      );
                    }),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          hasNegative
                              ? Icons.error_outline
                              : (difference == 0
                                  ? Icons.check_circle
                                  : (difference > 0 ? Icons.error_outline : Icons.warning_amber)),
                          size: 16,
                          color: hasNegative
                              ? RinariColors.expense
                              : (difference == 0
                                  ? RinariColors.income
                                  : (difference > 0 ? RinariColors.expense : RinariColors.warning)),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            hasNegative
                                ? (l10n?.allocationNegativeError ?? 'Nilai alokasi tidak boleh bernilai negatif.')
                                : (difference == 0
                                    ? 'Alokasi pas 100% seimbang (${CurrencyFormatter.format(splitTotal, currency: widget.wallet.currency)})'
                                    : (difference > 0
                                        ? 'Kelebihan alokasi: +${CurrencyFormatter.format(difference, currency: widget.wallet.currency)}'
                                        : 'Sisa belum dialokasikan: ${CurrencyFormatter.format(difference.abs(), currency: widget.wallet.currency)}')),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: hasNegative
                                  ? RinariColors.expense
                                  : (difference == 0
                                      ? RinariColors.income
                                      : (difference > 0 ? RinariColors.expense : RinariColors.warning)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Tombol Aksi
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n?.cancel ?? 'Tunda / Nanti Saja'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isAllocationValid ? _confirmAndSave : null,
                    child: Text(l10n?.save ?? 'Simpan Rekonsiliasi'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

