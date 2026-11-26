import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/rinari_balance_card.dart';
import '../../core/widgets/rinari_journal_item_card.dart';
import '../../core/widgets/rinari_section_header.dart';
import '../../l10n/app_localizations.dart';
import '../journal/transaction_detail_sheet.dart';
import '../journals/journal_management_screen.dart';
import '../wallets/wallets_screen.dart';

class HomeScreen extends StatelessWidget {
  final RinariState state;
  final VoidCallback onNavigateToJournal;
  final VoidCallback onOpenQuickCapture;

  const HomeScreen({
    super.key,
    required this.state,
    required this.onNavigateToJournal,
    required this.onOpenQuickCapture,
  });

  String _getGreeting(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hour = DateTime.now().hour;
    if (hour < 11) return l10n?.greetingMorning ?? 'Selamat Pagi';
    if (hour < 15) return l10n?.greetingAfternoon ?? 'Selamat Siang';
    if (hour < 18) return l10n?.greetingEvening ?? 'Selamat Sore';
    return l10n?.greetingNight ?? 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final recentItems = state.recentTransactions;

        return RefreshIndicator(
          onRefresh: () async {
            // Simulasi pull to refresh
            await Future.delayed(const Duration(milliseconds: 300));
          },
          color: RinariColors.brandPrimary,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Greeting & Date Header
                Text(
                  '${_getGreeting(context)}, ${state.userName}',
                  style: RinariTypography.titleLargeOf(context).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  CurrencyFormatter.formatDate(
                    DateTime.now(),
                    pattern: state.dateFormat,
                    locale: state.currentLocale.languageCode,
                  ),
                  style: RinariTypography.bodyMediumOf(context),
                ),
                const SizedBox(height: 10),

                // Indikator Jurnal Aktif & Peringatan Rekonsiliasi
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => JournalManagementScreen(state: state),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: RinariColors.surfaceVariantOf(context),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: RinariColors.borderOf(context)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.book_outlined,
                              size: 15,
                              color: Theme.of(context).brightness == Brightness.dark
                                  ? RinariColors.emerald
                                  : RinariColors.brandPrimary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              l10n?.activeJournalPrefix(state.activeJournal?.name ?? 'Personal') ??
                                  'Jurnal: ${state.activeJournal?.name ?? 'Personal'}',
                              style: RinariTypography.captionOf(context).copyWith(
                                fontWeight: FontWeight.w700,
                                color: RinariColors.textPrimaryOf(context),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_drop_down,
                              size: 18,
                              color: RinariColors.textSecondaryOf(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (state.hasPendingReconciliation)
                      InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => WalletsScreen(state: state),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: RinariColors.warning.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: RinariColors.warning.withOpacity(0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                size: 14,
                                color: RinariColors.warning,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                l10n?.reconciliationRequiredBadge(state.pendingReconciliationWallets.length) ??
                                    'Rekonsiliasi (${state.pendingReconciliationWallets.length})',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: RinariColors.warning,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),

                if (state.hasPendingReconciliation) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WalletsScreen(state: state),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: RinariColors.warning.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: RinariColors.warning.withOpacity(0.4)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.info_outline, color: RinariColors.warning, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              l10n?.reconciliationWarningBanner(state.pendingReconciliationWallets.length) ??
                                  'Ada ${state.pendingReconciliationWallets.length} dompet perlu rekonsiliasi kepemilikan. Ketuk untuk selesaikan.',
                              style: RinariTypography.captionOf(context).copyWith(
                                color: RinariColors.textPrimaryOf(context),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const Icon(Icons.chevron_right, size: 18, color: RinariColors.warning),
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 14),

                // Core Balance Card
                RinariBalanceCard(
                  totalBalance: state.totalBalance,
                  isMasked: state.isBalanceMasked,
                  onToggleMask: state.toggleBalanceMask,
                  monthlyIncome: state.monthlyIncome,
                  monthlyExpense: state.monthlyExpense,
                  expenseChangePercent: state.expenseChangePercent,
                  currency: state.activeJournalCurrency,
                  balancesByCurrency: state.balancesByCurrency,
                  monthlyIncomeByCurrency: state.monthlyIncomeByCurrency,
                  monthlyExpenseByCurrency: state.monthlyExpenseByCurrency,
                ),
                const SizedBox(height: 16),

                // Quick Action Banner
                InkWell(
                  onTap: onOpenQuickCapture,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: RinariColors.brandPrimaryLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: RinariColors.brandPrimary.withOpacity(0.15)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: RinariColors.brandPrimary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.flash_on, color: RinariColors.textInverse, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n?.quickRecordNewExpense ?? 'Catat Pengeluaran Baru',
                                style: RinariTypography.titleMedium.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                l10n?.quickRecordHint ?? 'Ketik "Kopi 18k" atau "Makan siang 25rb"...',
                                style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.arrow_forward_ios, size: 14, color: RinariColors.textSecondaryOf(context)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Ringkasan Dompet Aktif
                RinariSectionHeader(
                  title: l10n?.walletsAndAccounts ?? 'Dompet & Rekening',
                  actionText: l10n?.manage ?? 'Kelola',
                  onActionTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WalletsScreen(state: state),
                      ),
                    );
                  },
                ),
                _buildWalletsHorizontalRow(context),
                const SizedBox(height: 20),

                // Aktivitas Terbaru (Recent Transactions)
                RinariSectionHeader(
                  title: l10n?.recentActivity ?? 'Aktivitas Terbaru',
                  actionText: l10n?.viewAllJournal ?? 'Lihat Semua Jurnal',
                  onActionTap: onNavigateToJournal,
                ),

                if (recentItems.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: RinariColors.surfaceOf(context),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: RinariColors.borderOf(context)),
                    ),
                    child: Center(
                      child: Text(
                        l10n?.noTransactionsToday ?? 'Belum ada transaksi tercatat hari ini.',
                        style: RinariTypography.bodyMediumOf(context),
                      ),
                    ),
                  )
                else
                  ...recentItems.map((item) {
                    final walletName = state.getWalletName(item.walletId);
                    return RinariJournalItemCard(
                      item: item,
                      walletName: walletName,
                      currency: state.getWalletCurrency(item.walletId),
                      onTap: () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (_) => TransactionDetailSheet(
                            item: item,
                            state: state,
                          ),
                        );
                      },
                    );
                  }),

                const SizedBox(height: 88),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWalletsHorizontalRow(BuildContext context) {
    return SizedBox(
      height: 84,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: state.activeWallets.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final wallet = state.activeWallets[index];
          return Container(
            width: 156,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: RinariColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: RinariColors.borderOf(context), width: 1.0),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Icon(
                      wallet.icon,
                      size: 14,
                      color: Theme.of(context).brightness == Brightness.dark
                          ? RinariColors.emerald
                          : RinariColors.brandPrimary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        wallet.name,
                        style: RinariTypography.labelSmallOf(context).copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    state.isBalanceMasked
                        ? '${CurrencyFormatter.getSymbol(wallet.currency)} ••••••'
                        : CurrencyFormatter.format(wallet.balance, currency: wallet.currency),
                    style: RinariTypography.financialAmount.copyWith(
                      fontSize: 13,
                      color: RinariColors.textPrimaryOf(context),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
