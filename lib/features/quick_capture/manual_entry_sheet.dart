import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/models/transaction_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/monetary_input_validator.dart';
import '../../core/utils/security_sanitizer.dart';
import '../../core/utils/transaction_calendar.dart';
import '../../l10n/app_localizations.dart';

class ManualEntrySheet extends StatefulWidget {
  final RinariState state;

  const ManualEntrySheet({super.key, required this.state});

  @override
  State<ManualEntrySheet> createState() => _ManualEntrySheetState();
}

class _ManualEntrySheetState extends State<ManualEntrySheet> {
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  TransactionType _selectedType = TransactionType.expense;
  late String _selectedCategoryId;
  String? _selectedWalletId;
  bool _isSaving = false;

  List<CategoryItem> _getJournalCategories() {
    return widget.state.categories.where((c) => c.type == _selectedType).toList();
  }

  @override
  void initState() {
    super.initState();
    final cats = _getJournalCategories();
    _selectedCategoryId = cats.isNotEmpty ? cats.first.id : '';
    final defaultId = widget.state.defaultWalletIdOrNull;
    if (defaultId != null && widget.state.activeWallets.any((w) => w.id == defaultId)) {
      _selectedWalletId = defaultId;
    } else if (widget.state.activeWallets.isNotEmpty) {
      _selectedWalletId = widget.state.activeWallets.first.id;
    } else {
      _selectedWalletId = null;
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context);
    final desc = _descController.text.trim();
    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n?.descEmptyError ?? 'Deskripsi catatan tidak boleh kosong')),
      );
      return;
    }

    final isFinancial = _selectedType != TransactionType.note;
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

    final typedCats = _getJournalCategories();
    final selectedCatValid = typedCats.any((c) => c.id == _selectedCategoryId);
    final String resolvedCategoryId = selectedCatValid
        ? _selectedCategoryId
        : (typedCats.isNotEmpty ? typedCats.first.id : '');

    if (isFinancial && resolvedCategoryId.isEmpty) {
      final typeLabel = _selectedType == TransactionType.income ? 'pemasukan' : 'pengeluaran';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kategori $typeLabel tidak tersedia di jurnal aktif.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    double amount = 0.0;

    if (isFinancial) {
      if (_selectedWalletId == null ||
          !widget.state.activeWallets.any((w) => w.id == _selectedWalletId)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.selectActiveWalletError ?? 'Pilih dompet aktif sebelum menyimpan transaksi finansial'),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      final walletCurrency = widget.state.getWalletCurrency(_selectedWalletId!);
      final validation = MonetaryInputValidator.parseAndValidate(
        rawText: _amountController.text,
        currencyCode: walletCurrency,
      );

      if (!validation.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validation.errorMessage ?? (l10n?.invalidAmountError ?? 'Masukkan nominal transaksi yang valid')),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      amount = validation.amount!;
    }

    final now = DateTime.now();
    final int tzOffsetMinutes = now.timeZoneOffset.inMinutes.clamp(-720, 840);
    final String tzName = resolveDeviceTimezoneName(
      offsetMinutes: tzOffsetMinutes,
      referenceNow: now,
    );
    final item = TransactionItem(
      id: 'tx_manual_${now.millisecondsSinceEpoch}',
      description: desc,
      amount: amount,
      type: _selectedType,
      categoryId: resolvedCategoryId,
      walletId: _selectedWalletId ?? '',
      journalId: activeJId,
      timestamp: now,
      timezoneName: tzName,
      timezoneOffsetMinutes: tzOffsetMinutes,
      isNote: !isFinancial,
    );

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.state.addTransaction(item);
      if (!mounted) return;
      Navigator.pop(context);

      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n?.noteSavedSuccess(desc) ?? 'Tersimpan: $desc'),
          backgroundColor: RinariColors.brandPrimary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan transaksi: ${SecuritySanitizer.sanitizeUiError(e)}'),
          backgroundColor: RinariColors.expense,
        ),
      );
    }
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

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(l10n?.manualEntryTitle ?? 'Pencatatan Manual', style: RinariTypography.titleLargeOf(context)),
                IconButton(
                  icon: Icon(Icons.close, size: 20, color: RinariColors.textSecondaryOf(context)),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Segmented Type Selector
            Row(
              children: [
                _buildTypeTab(l10n?.expense ?? 'Pengeluaran', TransactionType.expense),
                const SizedBox(width: 8),
                _buildTypeTab(l10n?.income ?? 'Pemasukan', TransactionType.income),
                const SizedBox(width: 8),
                _buildTypeTab(l10n?.noteTypeTab ?? 'Catatan', TransactionType.note),
              ],
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _descController,
              decoration: InputDecoration(
                labelText: _selectedType == TransactionType.note
                    ? (l10n?.descNoteLabel ?? 'Isi Catatan Refleksi')
                    : (l10n?.descLabel ?? 'Deskripsi Transaksi'),
                hintText: _selectedType == TransactionType.note
                    ? (l10n?.descNoteHint ?? 'Tulis rencanamu...')
                    : (l10n?.descHint ?? 'Misal: Kopi, Makan Siang...'),
              ),
            ),
            const SizedBox(height: 12),

            if (_selectedType != TransactionType.note) ...[
              Builder(
                builder: (context) {
                  final cur = _selectedWalletId != null && _selectedWalletId!.isNotEmpty
                      ? widget.state.getWalletCurrency(_selectedWalletId!)
                      : widget.state.activeJournalCurrency;
                  final sym = CurrencyFormatter.getSymbol(cur);
                  return TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: l10n?.amountLabel ?? 'Nominal',
                      prefixText: '$sym ',
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
            ],

            Builder(
              builder: (context) {
                final cats = _getJournalCategories();
                return DropdownButtonFormField<String>(
                  value: cats.any((c) => c.id == _selectedCategoryId)
                      ? _selectedCategoryId
                      : (cats.isNotEmpty ? cats.first.id : null),
                  decoration: InputDecoration(labelText: l10n?.categoryLabel ?? 'Kategori'),
                  hint: Text(cats.isNotEmpty ? (l10n?.categoryLabel ?? 'Pilih Kategori') : 'Tanpa Kategori'),
                  items: cats.map((cat) {
                    return DropdownMenuItem(
                      value: cat.id,
                      child: Row(
                        children: [
                          Icon(cat.icon, size: 16, color: RinariColors.textSecondaryOf(context)),
                          const SizedBox(width: 8),
                          Text(cat.name, style: RinariTypography.bodyMediumOf(context)),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: cats.isNotEmpty
                      ? (val) {
                          if (val != null) setState(() => _selectedCategoryId = val);
                        }
                      : null,
                );
              },
            ),
            const SizedBox(height: 12),

            if (_selectedType != TransactionType.note && widget.state.activeWallets.isEmpty) ...[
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

            DropdownButtonFormField<String>(
              value: widget.state.activeWallets.any((w) => w.id == _selectedWalletId)
                  ? _selectedWalletId
                  : null,
              decoration: InputDecoration(labelText: l10n?.walletLabel ?? 'Sumber Dana'),
              hint: Text(widget.state.activeWallets.isNotEmpty ? (l10n?.walletLabel ?? 'Pilih Dompet') : (l10n?.noActiveWalletWarning ?? 'Belum ada dompet aktif')),
              items: widget.state.activeWallets.map((w) {
                return DropdownMenuItem(
                  value: w.id,
                  child: Row(
                    children: [
                      Icon(w.icon, size: 16, color: RinariColors.textSecondaryOf(context)),
                      const SizedBox(width: 8),
                      Text(w.name, style: RinariTypography.bodyMediumOf(context)),
                    ],
                  ),
                );
              }).toList(),
              onChanged: widget.state.activeWallets.isNotEmpty
                  ? (val) {
                      if (val != null) setState(() => _selectedWalletId = val);
                    }
                  : null,
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (!_isSaving &&
                        (_selectedType == TransactionType.note ||
                            (_selectedWalletId != null &&
                                widget.state.activeWallets.any((w) => w.id == _selectedWalletId))))
                    ? _save
                    : null,
                child: Text(_selectedType == TransactionType.note
                    ? (l10n?.saveNote ?? 'Simpan Catatan')
                    : (l10n?.saveTransaction ?? 'Simpan Transaksi')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeTab(String label, TransactionType type) {
    final isSelected = _selectedType == type;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBg = isDark ? RinariColors.emerald : RinariColors.brandPrimary;
    final activeText = isDark ? RinariColors.darkBackground : RinariColors.textInverse;

    return Expanded(
      child: InkWell(
        onTap: () {
          setState(() {
            _selectedType = type;
            final cats = _getJournalCategories();
            if (cats.any((c) => c.id == _selectedCategoryId)) {
              // Pertahankan kategori jika tipe cocok
            } else {
              _selectedCategoryId = cats.isNotEmpty ? cats.first.id : '';
            }
          });
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeBg : RinariColors.surfaceVariantOf(context),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: Text(
              label,
              style: RinariTypography.labelSmall.copyWith(
                color: isSelected ? activeText : RinariColors.textPrimaryOf(context),
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
