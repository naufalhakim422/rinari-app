import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/models/transaction_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';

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

  void _saveChanges() {
    final desc = _descController.text.trim();
    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Deskripsi tidak boleh kosong'),
          backgroundColor: RinariColors.expense,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final double amount = widget.item.isNote
        ? 0.0
        : (double.tryParse(_amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0.0);

    final updated = widget.item.copyWith(
      description: desc,
      amount: amount,
      type: _selectedType,
      categoryId: _selectedCategoryId,
      walletId: _selectedWalletId,
      isNote: _selectedType == TransactionType.note,
    );

    widget.state.updateTransaction(updated);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Perubahan catatan berhasil disimpan'),
        backgroundColor: RinariColors.brandPrimary,
        duration: Duration(seconds: 2),
      ),
    );
  }

  void _confirmDelete() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Catatan?', style: RinariTypography.titleMedium),
        content: Text(
          'Catatan "${widget.item.description}" akan dihapus permanen dan saldo dompet akan dikembalikan.',
          style: RinariTypography.bodyMediumOf(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context);
              widget.state.deleteTransaction(widget.item.id);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Catatan berhasil dihapus'),
                  backgroundColor: RinariColors.expense,
                  duration: Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: RinariColors.expense),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                      _isEditing ? 'Edit Catatan' : 'Detail Aktivitas',
                      style: RinariTypography.titleLargeOf(context),
                    ),
                  ],
                ),
                IconButton(
                  icon: Icon(
                    _isEditing ? Icons.close : Icons.close,
                    size: 20,
                    color: RinariColors.textSecondaryOf(context),
                  ),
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
                    ? 'Catatan Reflektif'
                    : (widget.item.type == TransactionType.expense ? 'Pengeluaran' : 'Pemasukan'),
              ),
              if (!widget.item.isNote) ...[
                _buildMetaRow(context, 'Kategori', category.name),
                _buildMetaRow(context, 'Sumber Dana', walletName),
              ],
              _buildMetaRow(
                context,
                'Waktu',
                '${CurrencyFormatter.formatDate(widget.item.timestamp, pattern: widget.state.dateFormat)} • ${CurrencyFormatter.formatTime(widget.item.timestamp)}',
              ),
              if (widget.item.rawInputText != null)
                _buildMetaRow(context, 'Teks Asli Input', '"${widget.item.rawInputText}"'),

              const SizedBox(height: 20),

              // Action Buttons Row: Edit & Hapus
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _isEditing = true),
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Edit Catatan'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _confirmDelete,
                      icon: const Icon(Icons.delete_outline, size: 18, color: RinariColors.expense),
                      label: const Text('Hapus Data', style: TextStyle(color: RinariColors.expense)),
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
                    labelText: 'Catatan Refleksi Finansial',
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
                    labelText: 'Deskripsi Transaksi',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  style: RinariTypography.bodyLargeOf(context),
                  decoration: InputDecoration(
                    labelText: 'Nominal (Rp)',
                    prefixText: 'Rp ',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _selectedCategoryId,
                  decoration: InputDecoration(
                    labelText: 'Kategori',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                  ),
                  items: CategoryItem.defaultCategories.map((cat) {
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
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedCategoryId = val);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: (widget.state.activeWallets.any((w) => w.id == _selectedWalletId) ||
                          widget.state.wallets.any((w) => w.id == _selectedWalletId))
                      ? _selectedWalletId
                      : null,
                  decoration: InputDecoration(
                    labelText: 'Dompet / Rekening',
                    labelStyle: TextStyle(color: RinariColors.textSecondaryOf(context)),
                  ),
                  hint: Text(walletName),
                  items: [
                    ...widget.state.activeWallets.map((w) {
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
                    if (!widget.state.activeWallets.any((w) => w.id == _selectedWalletId) &&
                        widget.state.wallets.any((w) => w.id == _selectedWalletId))
                      ...widget.state.wallets.where((w) => w.id == _selectedWalletId).map((w) {
                        return DropdownMenuItem(
                          value: w.id,
                          child: Row(
                            children: [
                              Icon(w.icon, size: 16, color: RinariColors.textSecondaryOf(context)),
                              const SizedBox(width: 8),
                              Text('${w.name} (Diarsipkan)', style: RinariTypography.bodyMediumOf(context)),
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
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _saveChanges,
                      child: const Text('Simpan Perubahan'),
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
