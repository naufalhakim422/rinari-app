import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/models/transaction_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/monetary_input_validator.dart';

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

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = 'food';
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

  void _save() {
    final desc = _descController.text.trim();
    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Deskripsi catatan tidak boleh kosong')),
      );
      return;
    }

    final isFinancial = _selectedType != TransactionType.note;
    double amount = 0.0;

    if (isFinancial) {
      if (_selectedWalletId == null ||
          !widget.state.activeWallets.any((w) => w.id == _selectedWalletId)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Pilih dompet aktif sebelum menyimpan transaksi finansial'),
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
            content: Text(validation.errorMessage ?? 'Masukkan nominal transaksi yang valid'),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }

      amount = validation.amount!;
    }

    final now = DateTime.now();
    final item = TransactionItem(
      id: 'tx_manual_${now.millisecondsSinceEpoch}',
      description: desc,
      amount: amount,
      type: _selectedType,
      categoryId: _selectedCategoryId,
      walletId: _selectedWalletId ?? '',
      journalId: widget.state.activeJournalIdOrNull ?? '',
      timestamp: now,
      isNote: !isFinancial,
    );

    widget.state.addTransaction(item);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tersimpan: $desc'),
        backgroundColor: RinariColors.brandPrimary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                Text('Pencatatan Manual', style: RinariTypography.titleLargeOf(context)),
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
                _buildTypeTab('Pengeluaran', TransactionType.expense),
                const SizedBox(width: 8),
                _buildTypeTab('Pemasukan', TransactionType.income),
                const SizedBox(width: 8),
                _buildTypeTab('Catatan', TransactionType.note),
              ],
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _descController,
              decoration: InputDecoration(
                labelText: _selectedType == TransactionType.note ? 'Isi Catatan Refleksi' : 'Deskripsi Transaksi',
                hintText: _selectedType == TransactionType.note ? 'Tulis rencanamu...' : 'Misal: Kopi, Makan Siang...',
              ),
            ),
            const SizedBox(height: 12),

            if (_selectedType != TransactionType.note) ...[
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Nominal',
                  prefixText: 'Rp ',
                ),
              ),
              const SizedBox(height: 12),
            ],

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
              decoration: const InputDecoration(labelText: 'Sumber Dana'),
              hint: Text(widget.state.activeWallets.isNotEmpty ? 'Pilih Dompet' : 'Belum ada dompet aktif'),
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
                onPressed: (_selectedType == TransactionType.note ||
                        (_selectedWalletId != null &&
                            widget.state.activeWallets.any((w) => w.id == _selectedWalletId)))
                    ? _save
                    : null,
                child: const Text('Simpan Transaksi'),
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
            if (type == TransactionType.income) {
              _selectedCategoryId = 'salary';
            } else if (type == TransactionType.expense) {
              _selectedCategoryId = 'food';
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
