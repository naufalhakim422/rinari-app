import 'package:flutter/material.dart';
import '../../core/models/wallet.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../l10n/app_localizations.dart';
import 'add_wallet_sheet.dart';
import 'wallet_reconciliation_sheet.dart';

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

  void _openReconciliation(BuildContext context, Wallet wallet) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => WalletReconciliationSheet(
        wallet: wallet,
        state: state,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brandAccentColor = isDark ? RinariColors.emerald : RinariColors.brandPrimary;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.manageFundsTitle ?? 'Kelola Sumber Dana'),
      ),
      body: ListenableBuilder(
        listenable: state,
        builder: (context, _) {
          final active = state.activeWallets;
          final pending = state.pendingReconciliationWallets;

          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              // Indikator Jurnal Aktif
              Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceVariantOf(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: RinariColors.borderOf(context)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.book_outlined, size: 18, color: brandAccentColor),
                    const SizedBox(width: 8),
                    Text(
                      l10n?.activeJournalPrefixLabel ?? 'Jurnal Aktif: ',
                      style: RinariTypography.captionOf(context),
                    ),
                    Expanded(
                      child: Text(
                        state.activeJournal?.name ?? 'Personal',
                        style: RinariTypography.captionOf(context).copyWith(
                          fontWeight: FontWeight.w700,
                          color: RinariColors.textPrimaryOf(context),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // Banner Peringatan Rekonsiliasi Dompet (Jika Ada Dompet Ambigu)
              if (pending.isNotEmpty) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: RinariColors.warning.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: RinariColors.warning.withOpacity(0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: RinariColors.warning, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n?.pendingReconTitle ?? 'Rekonsiliasi Kepemilikan Dompet',
                              style: RinariTypography.titleMediumOf(context).copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: RinariColors.warning,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n?.pendingReconDesc(pending.length) ??
                            'Terdapat ${pending.length} dompet dari migrasi sebelumnya yang memerlukan penetapan kepemilikan jurnal. Saldo dompet tersebut belum dimasukkan ke total likuiditas.',
                        style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: pending.map((pw) {
                          return ActionChip(
                            avatar: const Icon(Icons.rule_folder_outlined, size: 16, color: RinariColors.warning),
                            label: Text(
                              '${l10n?.resolveNow ?? 'Rekonsiliasi'} ${pw.name}',
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                            ),
                            backgroundColor: RinariColors.surfaceOf(context),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                              side: BorderSide(color: RinariColors.warning.withOpacity(0.5)),
                            ),
                            onPressed: () => _openReconciliation(context, pw),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ],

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
                          ? (l10n?.totalActiveBalanceMulti ?? 'TOTAL LIKUIDITAS PER MATA UANG')
                          : (l10n?.totalActiveBalance ?? 'TOTAL LIKUIDITAS AKTIF'),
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
                          currency: state.balancesByCurrency.keys.firstOrNull ?? state.activeJournalCurrency,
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
                      l10n?.activeWalletsSubtitle(state.activeJournal?.name ?? 'Personal') ??
                          'Dari ${active.length} dompet aktif di jurnal ini.',
                      style: RinariTypography.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n?.activeWalletsSection ?? 'Daftar Dompet & Rekening',
                      style: RinariTypography.titleMediumOf(context).copyWith(
                        fontWeight: FontWeight.w700,
                        color: RinariColors.textPrimaryOf(context),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () => _openAddWallet(context),
                    icon: const Icon(Icons.add, size: 16),
                    label: Text(l10n?.manage ?? 'Tambah'),
                    style: TextButton.styleFrom(
                      foregroundColor: brandAccentColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Empty State jika jurnal belum memiliki dompet
              if (active.isEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
                  margin: const EdgeInsets.only(top: 8, bottom: 20),
                  decoration: BoxDecoration(
                    color: RinariColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: RinariColors.borderOf(context)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        size: 48,
                        color: RinariColors.textSecondaryOf(context).withOpacity(0.6),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n?.noActiveWalletWarning ?? 'Belum Ada Sumber Dana',
                        style: RinariTypography.titleMediumOf(context).copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        l10n?.noWalletsInJournalDesc(state.activeJournal?.name ?? 'Aktif') ??
                            'Jurnal "${state.activeJournal?.name ?? 'Aktif'}" belum memiliki dompet atau rekening. Tambahkan dompet (Cash, Bank, E-Wallet, Savings) untuk mulai mencatat keuangan.',
                        textAlign: TextAlign.center,
                        style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 13),
                      ),
                      const SizedBox(height: 18),
                      ElevatedButton.icon(
                        onPressed: () => _openAddWallet(context),
                        icon: const Icon(Icons.add, size: 18),
                        label: Text(l10n?.addNewWallet ?? 'Tambah Dompet Baru'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: brandAccentColor,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              else
                ...active.map((wallet) {
                  return InkWell(
                    onTap: wallet.isPendingReconciliation
                        ? () => _openReconciliation(context, wallet)
                        : null,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: RinariColors.surfaceOf(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: wallet.isPendingReconciliation
                              ? RinariColors.warning.withOpacity(0.6)
                              : RinariColors.borderOf(context),
                          width: wallet.isPendingReconciliation ? 1.5 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: wallet.isPendingReconciliation
                                  ? RinariColors.warning.withOpacity(0.12)
                                  : RinariColors.surfaceVariantOf(context),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              wallet.icon,
                              color: wallet.isPendingReconciliation
                                  ? RinariColors.warning
                                  : brandAccentColor,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        wallet.name,
                                        style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 15),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    if (wallet.isPendingReconciliation) ...[
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: RinariColors.warning.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: RinariColors.warning.withOpacity(0.5)),
                                        ),
                                        child: Text(
                                          l10n?.walletBadgeNeedsReconciliation ?? 'Perlu Rekonsiliasi',
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: RinariColors.warning,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 2),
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

