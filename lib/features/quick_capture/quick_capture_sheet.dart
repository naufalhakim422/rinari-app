import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/models/transaction_item.dart';
import '../../core/parser/quick_capture_parser.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../l10n/app_localizations.dart';
import 'manual_entry_sheet.dart';

class QuickCaptureSheet extends StatefulWidget {
  final RinariState state;

  const QuickCaptureSheet({super.key, required this.state});

  @override
  State<QuickCaptureSheet> createState() => _QuickCaptureSheetState();
}

class _QuickCaptureSheetState extends State<QuickCaptureSheet> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<ParsedItem> _parsedResults = [];
  bool _isParsed = false;
  bool _isProcessing = false;

  final List<String> _exampleChips = [
    'Beli kopi 18k',
    'Beli nasi goreng 15 ribu dan es teh 5 ribu',
    'Gaji masuk 5 juta',
    'Bayar listrik 250 ribu',
    '50000',
    'Hari ini harus lebih hemat buat liburan',
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        _focusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _inputController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _triggerParse() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isProcessing = true;
    });

    // Simulasi proses parsing lokal mikro (< 100ms)
    await Future.delayed(const Duration(milliseconds: 60));

    final results = QuickCaptureParser.parse(text);

    setState(() {
      _isProcessing = false;
      _isParsed = true;
      _parsedResults = results;
    });
  }

  void _saveAll() {
    if (_parsedResults.isEmpty) return;
    final l10n = AppLocalizations.of(context);

    final invalidFractionItem = _parsedResults.where((p) => p.hasUnsupportedFraction).firstOrNull;
    if (invalidFractionItem != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            l10n?.unsupportedFractionWarning(invalidFractionItem.description, invalidFractionItem.fractionalPart ?? '') ??
                'Transaksi "${invalidFractionItem.description}" memiliki nominal pecahan (${invalidFractionItem.fractionalPart}) yang belum didukung. Hapus atau gunakan nominal bulat.',
          ),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final hasFinancial = _parsedResults.any((p) => !p.isNote);
    if (hasFinancial && !widget.state.hasDefaultWallet) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n?.noActiveWalletWarning ?? 'Tidak ada dompet aktif. Buat atau aktifkan dompet terlebih dahulu.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final itemsToSave = <TransactionItem>[];

    for (int i = 0; i < _parsedResults.length; i++) {
      final p = _parsedResults[i];
      String resolvedCatId = p.categoryId;
      final activeJId = widget.state.activeJournalIdOrNull;
      if (activeJId != null && activeJId.isNotEmpty && activeJId != 'journal_default') {
        final clonedId = 'cat_${activeJId}_${p.categoryId}';
        if (widget.state.categories.any((c) => c.id == clonedId)) {
          resolvedCatId = clonedId;
        } else if (widget.state.categories.any((c) => c.id == p.categoryId)) {
          resolvedCatId = p.categoryId;
        } else if (widget.state.categories.isNotEmpty) {
          resolvedCatId = widget.state.categories.first.id;
        } else {
          resolvedCatId = '';
        }
      }

      itemsToSave.add(
        TransactionItem(
          id: 'tx_qc_${now.millisecondsSinceEpoch}_$i',
          description: p.description,
          amount: p.amount,
          type: p.type,
          categoryId: resolvedCatId,
          walletId: widget.state.defaultWalletIdOrNull ?? '',
          journalId: activeJId ?? '',
          timestamp: now,
          rawInputText: p.rawSegment,
          isNote: p.isNote,
        ),
      );
    }

    widget.state.addTransactions(itemsToSave);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          itemsToSave.length == 1
              ? (l10n?.noteSavedSuccess(itemsToSave.first.description) ?? 'Tersimpan: ${itemsToSave.first.description}')
              : (l10n?.multipleNotesSavedSuccess(itemsToSave.length) ?? '${itemsToSave.length} catatan berhasil disimpan'),
        ),
        backgroundColor: RinariColors.brandPrimary,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _openManualEntry() {
    Navigator.pop(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ManualEntrySheet(state: widget.state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: RinariColors.surfaceOf(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 14,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Drag Handle & Manual Switch
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: _openManualEntry,
                  icon: const Icon(Icons.tune, size: 16),
                  label: Text(l10n?.manualFormButton ?? 'Form Manual', style: const TextStyle(fontSize: 13)),
                  style: TextButton.styleFrom(
                    foregroundColor: RinariColors.textSecondaryOf(context),
                    padding: EdgeInsets.zero,
                  ),
                ),
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: RinariColors.borderOf(context),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, size: 20, color: RinariColors.textSecondaryOf(context)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Title
            Row(
              children: [
                const Icon(Icons.flash_on, color: RinariColors.emerald, size: 20),
                const SizedBox(width: 6),
                Text(
                  _isParsed
                      ? (l10n?.confirmNoteTitle ?? 'Konfirmasi Catatan')
                      : (l10n?.quickCaptureTitle ?? 'Quick Capture'),
                  style: RinariTypography.titleLargeOf(context),
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (!_isParsed) ...[
              // INPUT STATE
              TextField(
                controller: _inputController,
                focusNode: _focusNode,
                autofocus: true,
                maxLines: 4,
                minLines: 2,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.newline,
                cursorColor: Theme.of(context).brightness == Brightness.dark
                    ? RinariColors.emerald
                    : RinariColors.brandPrimary,
                style: RinariTypography.bodyLargeOf(context).copyWith(
                  fontSize: 16,
                  color: RinariColors.textPrimaryOf(context),
                ),
                decoration: InputDecoration(
                  hintText: l10n?.quickCaptureHint ?? 'Ketik secepat bercerita...\nContoh: "Beli kopi 18k", "Warteg 25rb sama parkir 2rb"',
                  hintStyle: RinariTypography.bodyMediumOf(context).copyWith(
                    color: RinariColors.textSecondaryOf(context),
                  ),
                  filled: true,
                  fillColor: RinariColors.surfaceVariantOf(context),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: RinariColors.borderOf(context)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: RinariColors.borderOf(context)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? RinariColors.emerald
                          : RinariColors.brandPrimary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Action Trigger Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _triggerParse,
                  icon: _isProcessing
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.auto_awesome, size: 18),
                  label: Text(_isProcessing
                      ? (l10n?.analyzing ?? 'Menganalisis...')
                      : (l10n?.processInput ?? 'Proses Masukan')),
                ),
              ),
              const SizedBox(height: 16),

              // Suggestion Example Chips
              Text(
                l10n?.inspirationExamples ?? 'CONTOH INSPIRASI CEPAT',
                style: RinariTypography.labelSmall.copyWith(letterSpacing: 0.8),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _exampleChips.map((chipText) {
                  return ActionChip(
                    label: Text(chipText, style: const TextStyle(fontSize: 12)),
                    backgroundColor: RinariColors.surfaceVariantOf(context),
                    side: BorderSide(color: RinariColors.borderOf(context), width: 0.8),
                    onPressed: () {
                      _inputController.text = chipText;
                      _triggerParse();
                    },
                  );
                }).toList(),
              ),
            ] else ...[
              // PREVIEW STATE (Parsed Items List)
              Text(
                l10n?.originalText(_inputController.text) ?? 'Teks Asli: "${_inputController.text}"',
                style: RinariTypography.bodyMedium.copyWith(fontStyle: FontStyle.italic),
              ),
              const SizedBox(height: 12),

              ..._parsedResults.asMap().entries.map((entry) {
                final index = entry.key;
                final item = entry.value;
                return _buildParsedItemCard(index, item);
              }),

              const SizedBox(height: 12),

              if (!widget.state.hasDefaultWallet && _parsedResults.any((p) => !p.isNote)) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: RinariColors.expense.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: RinariColors.expense.withOpacity(0.25)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.account_balance_wallet_outlined, size: 20, color: RinariColors.expense),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n?.noActiveWalletWarning ??
                              'Belum ada dompet aktif. Tambahkan dompet di menu Sumber Dana sebelum mencatat transaksi finansial.',
                          style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Action Buttons Row: Simpan / Edit Ulang
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _isParsed = false;
                        });
                      },
                      child: Text(l10n?.rewriteInput ?? 'Ketik Ulang'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: (!widget.state.hasDefaultWallet && _parsedResults.any((p) => !p.isNote))
                          ? null
                          : _saveAll,
                      child: Text(
                        _parsedResults.length > 1
                            ? (l10n?.saveMultipleNotes(_parsedResults.length) ?? 'Simpan ${_parsedResults.length} Catatan')
                            : (l10n?.saveNote ?? 'Simpan Catatan'),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildParsedItemCard(int index, ParsedItem item) {
    final category = CategoryItem.getById(item.categoryId);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.isNote ? RinariColors.surfaceParchmentOf(context) : RinariColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: item.isAmbiguous ? RinariColors.expense : RinariColors.borderOf(context),
          width: item.isAmbiguous ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Ambiguous Input Warning Banner
          if (item.isAmbiguous) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: RinariColors.expenseLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.help_outline, size: 16, color: RinariColors.expense),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          AppLocalizations.of(context)?.ambiguousWarning ?? 'Arah transaksi belum jelas. Pilih salah satu:',
                          style: RinariTypography.labelSmall.copyWith(color: RinariColors.expense),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _parsedResults[index] = item.copyWith(
                              type: TransactionType.expense,
                              isAmbiguous: false,
                            );
                          });
                        },
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        child: Text(AppLocalizations.of(context)?.expense ?? 'Pengeluaran', style: const TextStyle(fontSize: 11)),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _parsedResults[index] = item.copyWith(
                              type: TransactionType.income,
                              isAmbiguous: false,
                            );
                          });
                        },
                        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
                        child: Text(AppLocalizations.of(context)?.income ?? 'Pemasukan', style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],

          Row(
            children: [
              // Icon Badge
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: item.isNote
                      ? RinariColors.noteLight
                      : (item.type == TransactionType.expense ? RinariColors.expenseLight : RinariColors.incomeLight),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item.isNote ? Icons.edit_note : category.icon,
                  size: 18,
                  color: item.isNote
                      ? RinariColors.note
                      : (item.type == TransactionType.expense ? RinariColors.expense : RinariColors.income),
                ),
              ),
              const SizedBox(width: 10),

              // Description Title & Type
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.description,
                      style: RinariTypography.titleMedium.copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      item.isNote
                          ? 'Financial Note'
                          : '${category.name} • ${item.type == TransactionType.expense ? "Pengeluaran" : "Pemasukan"}',
                      style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),

              // Amount or Note Tag
              if (!item.isNote)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    CurrencyFormatter.format(item.amount, currency: widget.state.defaultWallet?.currency ?? widget.state.currencyCode),
                    style: RinariTypography.financialAmount.copyWith(
                      color: item.type == TransactionType.expense ? RinariColors.expense : RinariColors.income,
                    ),
                  ),
                ),

              // Delete parsed item if multi
              if (_parsedResults.length > 1)
                IconButton(
                  icon: const Icon(Icons.close, size: 16, color: RinariColors.textTertiary),
                  onPressed: () {
                    setState(() {
                      _parsedResults.removeAt(index);
                    });
                  },
                ),
            ],
          ),
          if (item.hasUnsupportedFraction) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: RinariColors.expenseLight,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: RinariColors.expense.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 14, color: RinariColors.expense),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.validationError ??
                          'Nominal pecahan (${item.fractionalPart}) belum didukung pada penyimpanan saat ini. Gunakan nominal bulat.',
                      style: RinariTypography.labelSmall.copyWith(
                        color: RinariColors.expense,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
