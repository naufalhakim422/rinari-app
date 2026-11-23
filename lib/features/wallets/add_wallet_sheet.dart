import 'package:flutter/material.dart';
import '../../core/models/wallet.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';

class AddWalletSheet extends StatefulWidget {
  final RinariState state;

  const AddWalletSheet({super.key, required this.state});

  @override
  State<AddWalletSheet> createState() => _AddWalletSheetState();
}

class _AddWalletSheetState extends State<AddWalletSheet> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _balanceController = TextEditingController();
  WalletType _selectedType = WalletType.bank;
  late String _selectedCurrency;

  static const List<String> _supportedCurrencies = ['IDR', 'MYR', 'SGD', 'JPY', 'SAR', 'USD', 'EUR'];

  @override
  void initState() {
    super.initState();
    _selectedCurrency = _supportedCurrencies.contains(widget.state.currencyCode)
        ? widget.state.currencyCode
        : 'IDR';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _saveWallet() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama dompet tidak boleh kosong')),
      );
      return;
    }

    final rawText = _balanceController.text.trim();
    double balance = 0.0;
    if (rawText.isNotEmpty) {
      if (_selectedCurrency == 'IDR' || _selectedCurrency == 'JPY') {
        balance = (double.tryParse(rawText.replaceAll('.', '').replaceAll(',', '')) ?? 0.0).roundToDouble();
      } else {
        String sanitized = rawText;
        if (sanitized.contains(',') && sanitized.contains('.')) {
          if (sanitized.lastIndexOf('.') > sanitized.lastIndexOf(',')) {
            sanitized = sanitized.replaceAll(',', '');
          } else {
            sanitized = sanitized.replaceAll('.', '').replaceAll(',', '.');
          }
        } else if (sanitized.contains(',')) {
          sanitized = sanitized.replaceAll(',', '.');
        }
        balance = double.tryParse(sanitized) ?? 0.0;
      }
    }

    final now = DateTime.now();
    final newWallet = Wallet(
      id: 'wallet_${now.millisecondsSinceEpoch}',
      name: name,
      type: _selectedType,
      balance: balance,
      currency: _selectedCurrency,
    );

    widget.state.addWallet(newWallet);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Dompet "$name" berhasil ditambahkan'),
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? RinariColors.emerald
            : RinariColors.brandPrimary,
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
            Text('Tambah Sumber Dana Baru', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 16),

            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nama Dompet / Rekening',
                hintText: 'Misal: Bank Mandiri, OVO, Kas Harian',
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _selectedCurrency,
              decoration: const InputDecoration(labelText: 'Mata Uang Dompet'),
              items: _supportedCurrencies.map((cur) {
                return DropdownMenuItem(
                  value: cur,
                  child: Text(cur),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedCurrency = val);
              },
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _balanceController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Saldo Awal ($_selectedCurrency)',
                prefixText: '$_selectedCurrency ',
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<WalletType>(
              value: _selectedType,
              decoration: const InputDecoration(labelText: 'Tipe Dompet'),
              items: WalletType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Text(type.name.toUpperCase()),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedType = val);
              },
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveWallet,
                child: const Text('Simpan Dompet'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
