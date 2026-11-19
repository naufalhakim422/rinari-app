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
    final double amount = double.tryParse(_amountController.text.replaceAll('.', '')) ?? 0.0;
    final updated = widget.item.copyWith(
      description: _descController.text.trim(),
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
        content: Text('Perubahan transaksi berhasil disimpan'),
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
              Navigator.pop(ctx); // tutup dialog
              Navigator.pop(context); // tutup bottom sheet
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final category = CategoryItem.getById(_selectedCategoryId);
    final wallet = widget.state.wallets.firstWhere(
      (w) => w.id == _selectedWalletId,
      orElse: () => widget.state.wallets.first,
    );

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

            // Top Header: Title & Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _isEditing ? 'Edit Catatan' : 'Detail Aktivitas',
                  style: RinariTypography.titleLargeOf(context),
                ),
                Row(
                  children: [
                    IconButton(
                      icon: Icon(
                        _isEditing ? Icons.close : Icons.edit_outlined,
                        size: 20,
                        color: RinariColors.textSecondaryOf(context),
                      ),
                      onPressed: () {
                        setState(() {
                          _isEditing = !_isEditing;
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: RinariColors.expense),
                      onPressed: _confirmDelete,
                    ),
                  ],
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
                  color: RinariColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item.description,
                      style: RinariTypography.titleMedium.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 6),
                    if (!widget.item.isNote)
                      Text(
                        CurrencyFormatter.format(widget.item.amount),
                        style: RinariTypography.display.copyWith(
                          fontSize: 24,
                          color: widget.item.type == TransactionType.expense
                              ? RinariColors.expense
                              : RinariColors.income,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Metadata List
              _buildMetaRow(context, 'Tipe', widget.item.isNote ? 'Catatan Reflektif' : (widget.item.type == TransactionType.expense ? 'Pengeluaran' : 'Pemasukan')),
              _buildMetaRow(context, 'Kategori', category.name),
              _buildMetaRow(context, 'Sumber Dana', wallet.name),
              _buildMetaRow(context, 'Waktu', '${CurrencyFormatter.formatDate(widget.item.timestamp)} • ${CurrencyFormatter.formatTime(widget.item.timestamp)}'),
              if (widget.item.rawInputText != null)
                _buildMetaRow(context, 'Teks Asli Input', '"${widget.item.rawInputText}"'),
            ] else ...[
              // EDIT FORM MODE
              TextField(
                controller: _descController,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi Catatan',
                ),
              ),
              const SizedBox(height: 12),

              if (_selectedType != TransactionType.note) ...[
                TextField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Dropdown Kategori
              DropdownButtonFormField<String>(
                value: _selectedCategoryId,
                decoration: const InputDecoration(labelText: 'Kategori'),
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

              // Dropdown Dompet
              DropdownButtonFormField<String>(
                value: _selectedWalletId,
                decoration: const InputDecoration(labelText: 'Dompet / Rekening'),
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
                onChanged: (val) {
                  if (val != null) setState(() => _selectedWalletId = val);
                },
              ),
              const SizedBox(height: 20),

              // Save Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saveChanges,
                  child: const Text('Simpan Perubahan'),
                ),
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
