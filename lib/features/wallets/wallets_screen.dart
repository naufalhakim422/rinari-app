import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import 'add_wallet_sheet.dart';

class WalletsScreen extends StatelessWidget {
  final RinariState state;

  const WalletsScreen({super.key, required this.state});

  void _openAddWallet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddWalletSheet(state: state),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kelola Sumber Dana'),
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final active = state.activeWallets;

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              // Ringkasan Total Saldo Seluruh Dompet
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: RinariColors.brandPrimaryLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RinariColors.brandPrimary.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      state.balancesByCurrency.length > 1
                          ? 'TOTAL LIKUIDITAS PER MATA UANG'
                          : 'TOTAL LIKUIDITAS GABUNGAN',
                      style: RinariTypography.labelSmall.copyWith(
                        letterSpacing: 0.8,
                        color: RinariColors.brandPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (state.balancesByCurrency.length <= 1)
                      Text(
                        CurrencyFormatter.format(
                          state.balancesByCurrency.values.firstOrNull ?? 0,
                          currency: state.balancesByCurrency.keys.firstOrNull ?? state.currencyCode,
                        ),
                        style: RinariTypography.display.copyWith(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: RinariColors.brandPrimary,
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: state.balancesByCurrency.entries.map((entry) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  entry.key,
                                  style: RinariTypography.titleMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: RinariColors.brandPrimary,
                                  ),
                                ),
                                Text(
                                  CurrencyFormatter.format(entry.value, currency: entry.key),
                                  style: RinariTypography.financialAmount.copyWith(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: RinariColors.brandPrimary,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      'Dari ${active.length} dompet aktif.',
                      style: RinariTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Daftar Dompet & Rekening',
                      style: RinariTypography.titleMedium,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => _openAddWallet(context),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Tambah'),
                    style: TextButton.styleFrom(
                      foregroundColor: Theme.of(context).brightness == Brightness.dark
                          ? RinariColors.emerald
                          : RinariColors.brandPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              ...active.map((wallet) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final brandAccentColor = isDark ? RinariColors.emerald : RinariColors.brandPrimary;

                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: RinariColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: RinariColors.borderOf(context), width: 1.0),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: RinariColors.surfaceVariantOf(context),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(wallet.icon, color: brandAccentColor, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              wallet.name,
                              style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 15),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              wallet.typeLabel,
                              style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          CurrencyFormatter.format(wallet.balance, currency: wallet.currency),
                          style: RinariTypography.financialAmount.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}
