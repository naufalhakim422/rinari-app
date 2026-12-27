import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/models/transaction_item.dart';
import '../../core/models/wallet.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/monetary_input_validator.dart';
import '../../core/utils/security_sanitizer.dart';
import '../../l10n/app_localizations.dart';

class TransactionDetailSheet extends StatefulWidget {
  final TransactionItem item;
  final RinariState state;

  const TransactionDetailSheet({
    super.key,
    required this.item,
    required this.state,
  });

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  late TextEditingController _descController;
  late TextEditingController _amountController;
  late String _selectedCategoryId;
  late String _selectedWalletId;
  late TransactionType _selectedType;
  bool _isEditing = false;
  bool _isSaving = false;

  List<CategoryItem> get _availableCategories {
    final jId = widget.item.journalId;
    final list = widget.state.allCategoriesGlobal.where((c) => c.journalId == jId).toList();
    if (list.isNotEmpty) return list;
    return widget.state.categories;
  }

  List<Wallet> get _availableWallets {
    final jId = widget.item.journalId;
    final journalWallets = widget.state.allWalletsGlobal.where((w) => w.journalId == jId).toList();
    final baseList = journalWallets.isNotEmpty ? journalWallets : widget.state.wallets;

    if (!widget.item.isNote && widget.item.walletId.isNotEmpty) {
      final sourceCurrency = CurrencyFormatter.extractCurrencyCode(
        widget.state.getWalletCurrency(widget.item.walletId),
      ).toUpperCase();
      final sameCurrencyWallets = baseList
          .where((w) =>
              CurrencyFormatter.extractCurrencyCode(w.currency).toUpperCase() ==
              sourceCurrency)
          .toList();
      if (sameCurrencyWallets.isNotEmpty) {
        return sameCurrencyWallets;
      }
    }
    return baseList;
  }

  @override
  void initState() {
    super.initState();
    _descController = TextEditingController(text: widget.item.description);
    _amountController = TextEditingController(
      text: widget.item.amount > 0 ? widget.item.amount.toStringAsFixed(0) : '',
    );
    _selectedCategoryId = widget.item.categoryId;
    _selectedWalletId = widget.item.walletId;
    _selectedType = widget.item.type;
  }

  @override
  void dispose() {
    _descController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _saveChanges() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context);
    final desc = _descController.text.trim();
    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n?.descEmptyError ?? 'Deskripsi tidak boleh kosong'),
          backgroundColor: RinariColors.expense,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    double amount = 0.0;
    if (_selectedType != TransactionType.note) {
      final selectedWalletCur = widget.state.getWalletCurrency(_selectedWalletId);
      final rawText = _amountController.text.trim();
      final validation = MonetaryInputValidator.parseAndValidate(
        rawText: rawText,
        currencyCode: selectedWalletCur,
      );
      if (!validation.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validation.errorMessage ?? (l10n?.invalidAmountError ?? 'Nominal transaksi tidak valid')),
            backgroundColor: RinariColors.expense,
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }
      amount = validation.amount ?? 0.0;
      if (amount <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.amountMustBePositive ?? 'Nominal transaksi harus lebih dari 0'),
            backgroundColor: RinariColors.expense,
            duration: const Duration(seconds: 2),
          ),
        );
        return;
      }
    }

    final updated = widget.item.copyWith(
      description: desc,
      amount: amount,
      type: _selectedType,
      categoryId: _selectedCategoryId,
      walletId: _selectedWalletId,
      isNote: _selectedType == TransactionType.note,
    );

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.state.updateTransaction(updated);
      if (!mounted) return;
      Navigator.pop(context);

      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n?.saveChangesSuccess ?? 'Perubahan catatan berhasil disimpan'),
          backgroundColor: RinariColors.brandPrimary,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui transaksi: ${SecuritySanitizer.sanitizeUiError(e)}'),
          backgroundColor: RinariColors.expense,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _confirmDelete() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l10n?.deleteConfirmTitle ?? 'Hapus Catatan?', style: RinariTypography.titleMedium),
        content: Text(
          l10n?.deleteConfirmMessage(widget.item.description) ??
              'Catatan "${widget.item.description}" akan dihapus permanen dan saldo dompet akan dikembalikan.',
          style: RinariTypography.bodyMediumOf(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.cancel ?? 'Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (_isSaving) return;
              setState(() => _isSaving = true);
              final messenger = ScaffoldMessenger.of(context);
              try {
                await widget.state.deleteTransaction(widget.item.id);
                if (!mounted) return;
                Navigator.pop(context);

                messenger.showSnackBar(
                  SnackBar(
                    content: Text(l10n?.deleteSuccess ?? 'Catatan berhasil dihapus'),
                    backgroundColor: RinariColors.expense,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                setState(() => _isSaving = false);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Gagal menghapus transaksi: ${SecuritySanitizer.sanitizeUiError(e)}'),
                    backgroundColor: RinariColors.expense,
                    duration: const Duration(seconds: 3),
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: RinariColors.expense),
            child: Text(l10n?.deletePermanently ?? 'Hapus Permanen'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final category = CategoryItem.getById(_selectedCategoryId);
    final walletName = widget.state.getWalletName(_selectedWalletId);

    final isDark = Theme.of(context).brightness == Brightness.dark;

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
            // Drag Handle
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

            // Top Header: Title & Close/Cancel
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      widget.item.isNote ? Icons.edit_note : Icons.receipt_long_outlined,
                      size: 22,
                      color: isDark ? RinariColors.emerald : RinariColors.brandPrimary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isEditing
                          ? (l10n?.edit ?? 'Edit')
                          : (l10n?.transactionDetailTitle ?? 'Detail Catatan'),
                      style: RinariTypography.titleLargeOf(context),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  color: RinariColors.textSecondaryOf(context),
                  onPressed: () {
                    if (_isEditing) {
                      setState(() => _isEditing = false);
                    } else {
                      Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),

            if (!_isEditing) ...[
              // VIEW MODE
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceVariantOf(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: RinariColors.borderOf(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.description,
                      style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 17),
                    ),
                    if (!widget.item.isNote) ...[
                      const SizedBox(height: 8),
                      Text(
                        CurrencyFormatter.format(widget.item.amount, currency: widget.state.getWalletCurrency(widget.item.walletId)),
                        style: RinariTypography.display.copyWith(
                          fontSize: 24,
                          color: widget.item.type == TransactionType.expense
                              ? RinariColors.expense
                              : RinariColors.income,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Metadata List
              _buildMetaRow(
                context,
                'Tipe',
                widget.item.isNote
                    ? (l10n?.filterNote ?? 'Catatan Reflektif')
                    : (widget.item.type == TransactionType.expense
                        ? (l10n?.expense ?? 'Pengeluaran')
                        : (l10n?.income ?? 'Pemasukan')),
              ),
              if (!widget.item.isNote) ...[
                _buildMetaRow(context, l10n?.categoryLabel ?? 'Kategori', category.name),
                _buildMetaRow(context, l10n?.walletLabel ?? 'Sumber Dana', walletName),
              ],
              _buildMetaRow(
                context,
                l10n?.timeCreated ?? 'Waktu Dicatat',
                '${CurrencyFormatter.formatDate(widget.item.timestamp, pattern: widget.state.dateFormat, locale: widget.state.currentLocale.languageCode, timezoneOffsetMinutes: widget.item.timezoneOffsetMinutes)} • ${CurrencyFormatter.formatTime(widget.item.timestamp, timezoneOffsetMinutes: widget.item.timezoneOffsetMinutes)}',
              ),
              if (widget.item.rawInputText != null)
                _buildMetaRow(context, l10n?.rawInputTextLabel ?? 'Teks Input Asli', '"${widget.item.rawInputText}"'),

              const SizedBox(height: 20),

              // Action Buttons Row: Edit & Hapus
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _isEditing = true),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: Text(l10n?.edit ?? 'Edit Catatan'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _confirmDelete,
                      icon: const Icon(Icons.delete_outline, size: 18, color: RinariColors.expense),
                      label: Text(l10n?.deletePermanently ?? 'Hapus Data', style: const TextStyle(color: RinariColors.expense)),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: RinariColors.expense, width: 1.0),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // EDIT FORM MODE
              if (widget.item.isNote) ...[
                TextField(
                  controller: _descController,
                  maxLines: 5,
                  minLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  style: RinariTypography.bodyLargeOf(context),
                  decoration: InputDecoration(
                    labelText: l10n?.descNoteLabel ?? 'Catatan Refleksi Finansial',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                    alignLabelWithHint: true,
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _descController,
                  maxLines: 2,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  style: RinariTypography.bodyLargeOf(context),
                  decoration: InputDecoration(
                    labelText: l10n?.descLabel ?? 'Deskripsi Transaksi',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                  ),
                ),
                const SizedBox(height: 12),
                Builder(
                  builder: (context) {
                    final cur = widget.state.getWalletCurrency(_selectedWalletId);
                    final sym = CurrencyFormatter.getSymbol(cur);
                    return TextField(
                      controller: _amountController,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      style: RinariTypography.bodyLargeOf(context),
                      decoration: InputDecoration(
                        labelText: '${l10n?.amountLabel ?? 'Nominal'} ($cur)',
                        prefixText: '$sym ',
                        labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _availableCategories.any((c) => c.id == _selectedCategoryId)
                      ? _selectedCategoryId
                      : (_availableCategories.isNotEmpty ? _availableCategories.first.id : null),
                  decoration: InputDecoration(
                    labelText: l10n?.categoryLabel ?? 'Kategori',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                  ),
                  hint: Text(_availableCategories.isNotEmpty ? (l10n?.categoryLabel ?? 'Pilih Kategori') : 'Tanpa Kategori'),
                  items: _availableCategories.map((cat) {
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
                  onChanged: _availableCategories.isNotEmpty
                      ? (val) {
                          if (val != null) setState(() => _selectedCategoryId = val);
                        }
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _availableWallets.any((w) => w.id == _selectedWalletId)
                      ? _selectedWalletId
                      : null,
                  decoration: InputDecoration(
                    labelText: l10n?.walletLabel ?? 'Dompet / Rekening',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                  ),
                  hint: Text(walletName),
                  items: [
                    ..._availableWallets.where((w) => !w.isArchived).map((w) {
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
                    }),
                    if (_availableWallets.any((w) => w.id == _selectedWalletId && w.isArchived))
                      ..._availableWallets.where((w) => w.id == _selectedWalletId && w.isArchived).map((w) {
                        return DropdownMenuItem(
                          value: w.id,
                          child: Row(
                            children: [
                              Icon(w.icon, size: 16, color: RinariColors.textSecondaryOf(context)),
                              const SizedBox(width: 8),
                              Text(
                                l10n?.archivedItemLabel(w.name) ?? '${w.name} (Diarsipkan)',
                                style: RinariTypography.bodyMediumOf(context),
                              ),
                            ],
                          ),
                        );
                      }),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedWalletId = val);
                  },
                ),
              ],
              const SizedBox(height: 20),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _descController.text = widget.item.description;
                          _amountController.text =
                              widget.item.amount > 0 ? widget.item.amount.toStringAsFixed(0) : '';
                          _isEditing = false;
                        });
                      },
                      child: Text(l10n?.cancel ?? 'Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _saveChanges,
                      child: Text(l10n?.saveChanges ?? 'Simpan Perubahan'),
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

  Widget _buildMetaRow(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: RinariTypography.bodyMediumOf(context)),
          Flexible(
            child: Text(
              value,
              style: RinariTypography.bodyMediumOf(context).copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
