import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/models/transaction_item.dart';
import '../../core/models/wallet.dart';
import '../../core/parser/multilingual_normalizer.dart';
import '../../core/parser/quick_capture_ai_provider.dart';
import '../../core/parser/quick_capture_parser.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../l10n/app_localizations.dart';
import 'manual_entry_sheet.dart';

class QuickCaptureSheet extends StatefulWidget {
  final RinariState state;
  final HybridQuickCaptureEngine? engine;

  const QuickCaptureSheet({
    super.key,
    required this.state,
    this.engine,
  });

  @override
  State<QuickCaptureSheet> createState() => _QuickCaptureSheetState();
}

class _QuickCaptureSheetState extends State<QuickCaptureSheet> {
  final TextEditingController _inputController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<ParsedItem> _parsedResults = [];
  List<String?> _selectedWalletIds = [];
  bool _isParsed = false;
  bool _isProcessing = false;
  bool _isSaving = false;
  bool _isInputRtl = false;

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

    final engine = widget.engine;
    final List<ParsedItem> results;
    if (engine != null && engine.aiProvider.isConfigured) {
      final hintCurrency = widget.state.activeCurrencies.length == 1
          ? widget.state.activeCurrencies.first
          : null;
      final hybridResult = await engine.parse(
        text,
        activeCurrencyHint: hintCurrency,
      );
      results = hybridResult.items;
    } else {
      results = QuickCaptureParser.parse(text);
    }

    final resolvedWallets = results
        .map((item) => _resolveWalletSelectionForItem(item).autoSelectedId)
        .toList();

    if (!mounted) return;
    setState(() {
      _isProcessing = false;
      _isParsed = true;
      _parsedResults = results;
      _selectedWalletIds = resolvedWallets;
    });
  }

  String _paymentMethodLabel(WalletType type) {
    switch (type) {
      case WalletType.cash:
        return 'Cash';
      case WalletType.bank:
        return 'Bank';
      case WalletType.ewallet:
        return 'E-Wallet';
      case WalletType.savings:
        return 'Tabungan';
    }
  }

  ({
    String? autoSelectedId,
    List<Wallet> eligibleWallets,
    String? targetCurrency,
    String? warningMessage,
  }) _resolveWalletSelectionForItem(ParsedItem item) {
    if (item.isNote) {
      return (
        autoSelectedId: widget.state.defaultWalletIdOrNull,
        eligibleWallets: const [],
        targetCurrency: null,
        warningMessage: null,
      );
    }

    final journalWallets = widget.state.activeWallets;
    if (journalWallets.isEmpty) {
      return (
        autoSelectedId: null,
        eligibleWallets: const [],
        targetCurrency: item.detectedCurrency,
        warningMessage: 'Tambahkan dompet di menu Sumber Dana untuk memilih dompet item ini.',
      );
    }

    String? targetCurrency = item.detectedCurrency?.toUpperCase();
    if (targetCurrency == null) {
      final distinctCurrencies =
          journalWallets.map((w) => w.currency.toUpperCase()).toSet();
      if (distinctCurrencies.length == 1) {
        targetCurrency = distinctCurrencies.first;
      } else {
        return (
          autoSelectedId: null,
          eligibleWallets: journalWallets,
          targetCurrency: null,
          warningMessage:
              'Jurnal memiliki beberapa mata uang dan input tidak menyebut mata uang. Pilih dompet tujuan:',
        );
      }
    }

    final currencyMatches = journalWallets
        .where((w) => w.currency.toUpperCase() == targetCurrency)
        .toList();

    if (currencyMatches.isEmpty) {
      return (
        autoSelectedId: null,
        eligibleWallets: const [],
        targetCurrency: targetCurrency,
        warningMessage:
            'Dompet $targetCurrency tidak ditemukan di jurnal ini. Buat dompet $targetCurrency terlebih dahulu.',
      );
    }

    if (item.paymentMethod != null) {
      final methodMatches =
          currencyMatches.where((w) => w.type == item.paymentMethod).toList();
      if (methodMatches.length == 1) {
        return (
          autoSelectedId: methodMatches.first.id,
          eligibleWallets: currencyMatches,
          targetCurrency: targetCurrency,
          warningMessage: null,
        );
      }
      if (methodMatches.length > 1) {
        return (
          autoSelectedId: null,
          eligibleWallets: methodMatches,
          targetCurrency: targetCurrency,
          warningMessage:
              'Ditemukan ${methodMatches.length} dompet ${_paymentMethodLabel(item.paymentMethod!)} ($targetCurrency). Pilih salah satu:',
        );
      }
      return (
        autoSelectedId: null,
        eligibleWallets: currencyMatches,
        targetCurrency: targetCurrency,
        warningMessage:
            'Dompet ${_paymentMethodLabel(item.paymentMethod!)} ($targetCurrency) belum tersedia. Pilih dompet $targetCurrency secara manual:',
      );
    }

    if (currencyMatches.length == 1) {
      return (
        autoSelectedId: currencyMatches.first.id,
        eligibleWallets: currencyMatches,
        targetCurrency: targetCurrency,
        warningMessage: null,
      );
    }

    return (
      autoSelectedId: null,
      eligibleWallets: currencyMatches,
      targetCurrency: targetCurrency,
      warningMessage:
          'Ditemukan ${currencyMatches.length} dompet $targetCurrency. Pilih dompet yang sesuai:',
    );
  }

  String? _resolveCategoryIdForItem(ParsedItem item, String activeJournalId) {
    final journalCats = widget.state.categories
        .where((c) => c.type == item.type)
        .toList();
    if (journalCats.isEmpty) {
      return null;
    }

    final scopedId = activeJournalId == 'journal_default'
        ? item.categoryId
        : 'cat_${activeJournalId}_${item.categoryId}';

    final exactScoped = journalCats.where((c) => c.id == scopedId);
    if (exactScoped.isNotEmpty) {
      return exactScoped.first.id;
    }

    final exactDirect = journalCats.where((c) => c.id == item.categoryId);
    if (exactDirect.isNotEmpty) {
      return exactDirect.first.id;
    }

    final fallbackKey = switch (item.type) {
      TransactionType.expense => 'other_expense',
      TransactionType.income => 'other_income',
      TransactionType.note => 'thought',
    };
    final scopedFallbackId = activeJournalId == 'journal_default'
        ? fallbackKey
        : 'cat_${activeJournalId}_$fallbackKey';

    final typedFallback = journalCats.where(
      (c) => c.id == scopedFallbackId || c.id == fallbackKey,
    );
    if (typedFallback.isNotEmpty) {
      return typedFallback.first.id;
    }

    return journalCats.first.id;
  }

  Future<void> _saveAll() async {
    if (_parsedResults.isEmpty || _isSaving) return;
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

    final activeJId = widget.state.activeJournalIdOrNull;
    if (activeJId == null || activeJId.isEmpty || !widget.state.hasActiveJournal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jurnal aktif tidak ditemukan atau sudah diarsipkan.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final hasFinancial = _parsedResults.any((p) => !p.isNote);
    if (hasFinancial && widget.state.activeWallets.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n?.noActiveWalletWarning ?? 'Tidak ada dompet aktif. Buat atau aktifkan dompet terlebih dahulu.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final unconfirmedItem =
        _parsedResults.where((p) => p.requiresDirectionConfirmation).firstOrNull;
    if (unconfirmedItem != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            unconfirmedItem.ambiguityReason ??
                'Masih ada transaksi yang belum dikonfirmasi (${unconfirmedItem.description}). Pilih Pengeluaran atau Pemasukan terlebih dahulu.',
          ),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final itemsToSave = <TransactionItem>[];

    for (int i = 0; i < _parsedResults.length; i++) {
      final p = _parsedResults[i];
      final resolvedCatId = _resolveCategoryIdForItem(p, activeJId);

      if (!p.isNote && (resolvedCatId == null || resolvedCatId.isEmpty)) {
        final typeLabel = p.type == TransactionType.income ? 'Pemasukan' : 'Pengeluaran';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Kategori $typeLabel untuk transaksi "${p.description}" tidak tersedia di jurnal aktif. Periksa atau tambahkan kategori terlebih dahulu.',
            ),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      String resolvedWalletId = '';
      if (!p.isNote) {
        final resolution = _resolveWalletSelectionForItem(p);
        final pickedId = (i < _selectedWalletIds.length ? _selectedWalletIds[i] : null) ??
            resolution.autoSelectedId;
        final matchedWallet = pickedId == null
            ? null
            : widget.state.activeWallets.where((w) => w.id == pickedId).firstOrNull;

        if (matchedWallet == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                resolution.warningMessage ??
                    'Pilih dompet yang sesuai untuk transaksi "${p.description}".',
              ),
              backgroundColor: RinariColors.expense,
            ),
          );
          return;
        }

        if (p.detectedCurrency != null &&
            matchedWallet.currency.toUpperCase() != p.detectedCurrency!.toUpperCase()) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Transaksi "${p.description}" (${p.detectedCurrency}) tidak dapat disimpan ke dompet ${matchedWallet.name} (${matchedWallet.currency}).',
              ),
              backgroundColor: RinariColors.expense,
            ),
          );
          return;
        }

        resolvedWalletId = matchedWallet.id;
      }

      itemsToSave.add(
        TransactionItem(
          id: 'tx_qc_${now.millisecondsSinceEpoch}_$i',
          description: p.description,
          amount: p.amount,
          type: p.type,
          categoryId: resolvedCatId ?? '',
          walletId: resolvedWalletId,
          journalId: activeJId,
          timestamp: now,
          rawInputText: p.rawSegment,
          isNote: p.isNote,
        ),
      );
    }

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.state.addTransactions(itemsToSave);
      if (!mounted) return;
      Navigator.pop(context);

      messenger.showSnackBar(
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
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan transaksi: $e'),
          backgroundColor: RinariColors.expense,
          duration: const Duration(seconds: 3),
        ),
      );
    }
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
                textDirection: _isInputRtl ? TextDirection.rtl : null,
                textAlign: _isInputRtl ? TextAlign.right : TextAlign.start,
                onChanged: (val) {
                  final nextRtl = MultilingualNormalizer.containsRtl(val);
                  if (nextRtl != _isInputRtl) {
                    setState(() => _isInputRtl = nextRtl);
                  }
                },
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
                style: RinariTypography.labelSmallOf(context).copyWith(letterSpacing: 0.8),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _exampleChips.map((chipText) {
                  return ActionChip(
                    label: Text(
                      chipText,
                      style: RinariTypography.bodyMediumOf(context).copyWith(
                        fontSize: 12,
                        color: RinariColors.textPrimaryOf(context),
                      ),
                    ),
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
                style: RinariTypography.bodyMediumOf(context).copyWith(fontStyle: FontStyle.italic),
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
                      onPressed: (_isSaving || (!widget.state.hasDefaultWallet && _parsedResults.any((p) => !p.isNote)))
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

  void _updateParsedItemType(int index, ParsedItem item, TransactionType newType) {
    final nextIsDebtRepayment =
        newType == TransactionType.income && item.isDebtRepayment;
    final nextCategoryId = QuickCaptureParser.reclassifyCategoryForType(
      item.rawSegment,
      newType,
      isDebtRepayment: nextIsDebtRepayment,
    );
    setState(() {
      _parsedResults[index] = item.copyWith(
        type: newType,
        categoryId: nextCategoryId,
        isAmbiguous: false,
        hasDirectionConflict: false,
        clearAmbiguityReason: true,
        isDebtRepayment: nextIsDebtRepayment,
        confidence: item.confidence < ParsedItem.confidenceConfirmationThreshold
            ? 0.90
            : item.confidence,
      );
    });
  }

  Widget _buildParsedItemCard(int index, ParsedItem item) {
    final category = CategoryItem.getById(item.categoryId);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final walletResolution = _resolveWalletSelectionForItem(item);
    final selectedWalletId =
        index < _selectedWalletIds.length ? _selectedWalletIds[index] : walletResolution.autoSelectedId;
    final selectedWallet = selectedWalletId != null
        ? widget.state.activeWallets.where((w) => w.id == selectedWalletId).firstOrNull
        : null;
    final previewCurrency = item.detectedCurrency ??
        selectedWallet?.currency ??
        (widget.state.activeCurrencies.length == 1
            ? widget.state.activeCurrencies.first
            : widget.state.currencyCode);
    final bool needsDirectionConfirm = item.requiresDirectionConfirmation;
    final typeDescription = needsDirectionConfirm
        ? 'Perlu Konfirmasi Arah • Keyakinan ${(item.confidence * 100).round()}%'
        : (item.isDebtRepayment
            ? 'Pelunasan Piutang • Pemasukan'
            : '${category.name} • ${item.type == TransactionType.expense ? "Pengeluaran" : "Pemasukan"}');
    final methodTag = item.paymentMethod != null ? ' • ${_paymentMethodLabel(item.paymentMethod!)}' : '';
    final l10n = AppLocalizations.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: item.isNote ? RinariColors.surfaceParchmentOf(context) : RinariColors.surfaceVariantOf(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: (needsDirectionConfirm || (!item.isNote && selectedWallet == null))
              ? RinariColors.expense
              : RinariColors.borderOf(context),
          width: (needsDirectionConfirm || (!item.isNote && selectedWallet == null)) ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Confidence Gate & Ambiguous Input Confirmation Banner
          if (needsDirectionConfirm) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: isDark ? RinariColors.expense.withOpacity(0.14) : RinariColors.expenseLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.help_outline, size: 16, color: RinariColors.expense),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          item.ambiguityReason ??
                              l10n?.ambiguousWarning ??
                              'Arah transaksi belum jelas. Pilih salah satu:',
                          style: RinariTypography.labelSmallOf(context).copyWith(color: RinariColors.expense),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    alignment: WrapAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => _updateParsedItemType(index, item, TransactionType.expense),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          side: const BorderSide(color: RinariColors.expense),
                          foregroundColor: RinariColors.expense,
                        ),
                        child: Text(l10n?.expense ?? 'Pengeluaran', style: const TextStyle(fontSize: 11)),
                      ),
                      OutlinedButton(
                        onPressed: () => _updateParsedItemType(index, item, TransactionType.income),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          side: const BorderSide(color: RinariColors.income),
                          foregroundColor: RinariColors.income,
                        ),
                        child: Text(l10n?.income ?? 'Pemasukan', style: const TextStyle(fontSize: 11)),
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
                      ? (isDark ? RinariColors.note.withOpacity(0.2) : RinariColors.noteLight)
                      : (item.type == TransactionType.expense
                          ? (isDark ? RinariColors.expense.withOpacity(0.2) : RinariColors.expenseLight)
                          : (isDark ? RinariColors.income.withOpacity(0.2) : RinariColors.incomeLight)),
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
                      textDirection: MultilingualNormalizer.containsRtl(item.description)
                          ? TextDirection.rtl
                          : null,
                      style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      item.isNote
                          ? 'Financial Note'
                          : '$typeDescription$methodTag',
                      style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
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
                    CurrencyFormatter.format(item.amount, currency: previewCurrency),
                    style: RinariTypography.financialAmount.copyWith(
                      color: item.type == TransactionType.expense ? RinariColors.expense : RinariColors.income,
                    ),
                  ),
                ),

              // Delete parsed item if multi
              if (_parsedResults.length > 1)
                IconButton(
                  icon: Icon(Icons.close, size: 16, color: RinariColors.textSecondaryOf(context)),
                  onPressed: () {
                    setState(() {
                      _parsedResults.removeAt(index);
                      if (index < _selectedWalletIds.length) {
                        _selectedWalletIds.removeAt(index);
                      }
                    });
                  },
                ),
            ],
          ),

          // Per-item wallet matching status & selector
          if (!item.isNote) ...[
            const SizedBox(height: 8),
            if (walletResolution.eligibleWallets.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? RinariColors.expense.withOpacity(0.14) : RinariColors.expenseLight,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: RinariColors.expense.withOpacity(0.35)),
                ),
                child: Text(
                  walletResolution.warningMessage ??
                      'Dompet dengan mata uang yang sesuai tidak tersedia.',
                  style: RinariTypography.labelSmallOf(context).copyWith(
                    color: RinariColors.expense,
                    fontSize: 11,
                  ),
                ),
              )
            else ...[
              if (walletResolution.warningMessage != null && selectedWallet == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    walletResolution.warningMessage!,
                    style: RinariTypography.labelSmallOf(context).copyWith(
                      color: RinariColors.warning,
                      fontSize: 11,
                    ),
                  ),
                ),
              DropdownButtonFormField<String>(
                value: walletResolution.eligibleWallets.any((w) => w.id == selectedWalletId)
                    ? selectedWalletId
                    : null,
                isExpanded: true,
                isDense: true,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  labelText: 'Dompet (${walletResolution.targetCurrency ?? "Pilih Mata Uang"})',
                  labelStyle: RinariTypography.labelSmallOf(context),
                ),
                hint: Text(
                  'Pilih dompet (${walletResolution.targetCurrency ?? "Mata uang sesuai"})',
                  overflow: TextOverflow.ellipsis,
                  style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                ),
                items: walletResolution.eligibleWallets.map((w) {
                  return DropdownMenuItem<String>(
                    value: w.id,
                    child: Text(
                      '${w.name} (${w.currency} • ${w.typeLabel})',
                      overflow: TextOverflow.ellipsis,
                      style: RinariTypography.bodyMediumOf(context).copyWith(
                        fontSize: 12,
                        color: RinariColors.textPrimaryOf(context),
                      ),
                    ),
                  );
                }).toList(),
                onChanged: (val) {
                  setState(() {
                    while (_selectedWalletIds.length <= index) {
                      _selectedWalletIds.add(null);
                    }
                    _selectedWalletIds[index] = val;
                  });
                },
              ),
            ],
            if (!needsDirectionConfirm) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    final nextType = item.type == TransactionType.expense
                        ? TransactionType.income
                        : TransactionType.expense;
                    _updateParsedItemType(index, item, nextType);
                  },
                  icon: const Icon(Icons.swap_horiz, size: 14),
                  label: Text(
                    item.type == TransactionType.expense
                        ? 'Ubah ke ${l10n?.income ?? 'Pemasukan'}'
                        : 'Ubah ke ${l10n?.expense ?? 'Pengeluaran'}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ],
          ],

          if (item.hasUnsupportedFraction) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: isDark ? RinariColors.expense.withOpacity(0.14) : RinariColors.expenseLight,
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
                      style: RinariTypography.labelSmallOf(context).copyWith(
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
