import 'package:flutter/material.dart';
import '../../core/models/wallet.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/monetary_input_validator.dart';
import '../../l10n/app_localizations.dart';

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
  bool _isSaving = false;

  static const List<String> _supportedCurrencies = [
    'IDR',
    'MYR',
    'SGD',
    'JPY',
    'CNY',
    'SAR',
    'USD',
    'EUR',
  ];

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

  Future<void> _saveWallet() async {
    if (_isSaving) return;
    final l10n = AppLocalizations.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n?.walletNameEmptyError ?? 'Nama dompet tidak boleh kosong')),
      );
      return;
    }

    final rawText = _balanceController.text.trim();
    double balance = 0.0;
    if (rawText.isNotEmpty) {
      final validation = MonetaryInputValidator.parseAndValidate(
        rawText: rawText,
        currencyCode: _selectedCurrency,
      );
      if (!validation.isValid) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(validation.errorMessage ?? (l10n?.invalidAmountError ?? 'Nominal saldo awal tidak valid')),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }
      balance = validation.amount ?? 0.0;
      if (balance < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n?.initialBalanceNegativeError ?? 'Saldo awal tidak boleh negatif'),
            backgroundColor: RinariColors.expense,
          ),
        );
        return;
      }
    }

    final now = DateTime.now();
    final newWallet = Wallet(
      id: 'wallet_${now.millisecondsSinceEpoch}',
      journalId: widget.state.activeJournalId,
      name: name,
      type: _selectedType,
      balance: balance,
      currency: _selectedCurrency,
    );

    setState(() => _isSaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    try {
      await widget.state.addWallet(newWallet);
      if (!mounted) return;
      Navigator.pop(context);

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            l10n?.walletAddedSuccess(name, widget.state.activeJournal?.name ?? '') ??
                'Dompet "$name" berhasil ditambahkan ke jurnal ${widget.state.activeJournal?.name ?? ''}',
          ),
          backgroundColor: isDark
              ? RinariColors.emerald
              : RinariColors.brandPrimary,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan dompet: $e'),
          backgroundColor: RinariColors.expense,
        ),
      );
    }
  }

  String _getWalletTypeTitle(WalletType type, AppLocalizations? l10n) {
    switch (type) {
      case WalletType.cash:
        return l10n?.typeCash ?? 'Kas Tunai (Cash)';
      case WalletType.bank:
        return l10n?.typeBank ?? 'Rekening Bank (Bank)';
      case WalletType.ewallet:
        return l10n?.typeEwallet ?? 'Dompet Digital (E-Wallet)';
      case WalletType.savings:
        return l10n?.typeSavings ?? 'Tabungan Khusus (Savings)';
    }
  }

  IconData _getWalletTypeIcon(WalletType type) {
    switch (type) {
      case WalletType.cash:
        return Icons.account_balance_wallet_outlined;
      case WalletType.bank:
        return Icons.account_balance_outlined;
      case WalletType.ewallet:
        return Icons.phone_android_outlined;
      case WalletType.savings:
        return Icons.savings_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activeJournalName = widget.state.activeJournal?.name ?? 'Personal';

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
            Text(l10n?.addWalletTitle ?? 'Tambah Sumber Dana', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(Icons.book_outlined, size: 14, color: RinariColors.textSecondaryOf(context)),
                const SizedBox(width: 6),
                Text(
                  l10n?.destinationJournalPrefix(activeJournalName) ?? 'Dimasukkan ke Jurnal: $activeJournalName',
                  style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: l10n?.walletNameLabel ?? 'Nama Dompet / Rekening',
                hintText: l10n?.walletNameHint ?? 'Misal: Kas Harian, BCA Utama, GoPay, Tabungan Haji',
              ),
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<WalletType>(
              value: _selectedType,
              decoration: InputDecoration(labelText: l10n?.walletTypeLabel ?? 'Jenis Sumber Dana'),
              items: WalletType.values.map((type) {
                return DropdownMenuItem(
                  value: type,
                  child: Row(
                    children: [
                      Icon(_getWalletTypeIcon(type), size: 18, color: RinariColors.brandPrimary),
                      const SizedBox(width: 10),
                      Text(_getWalletTypeTitle(type, l10n)),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedType = val);
              },
            ),
            const SizedBox(height: 12),

            DropdownButtonFormField<String>(
              value: _selectedCurrency,
              decoration: InputDecoration(labelText: l10n?.currencyLabel ?? 'Mata Uang Dompet'),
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
                labelText: '${l10n?.initialBalanceLabel ?? 'Saldo Awal'} ($_selectedCurrency)',
                hintText: l10n?.initialBalanceHint ?? '0',
                prefixText: '$_selectedCurrency ',
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveWallet,
                child: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l10n?.saveWallet ?? 'Simpan Sumber Dana'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
