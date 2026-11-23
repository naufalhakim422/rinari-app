import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/rinari_balance_card.dart';
import '../../core/widgets/rinari_journal_item_card.dart';
import '../../core/widgets/rinari_section_header.dart';
import '../journal/transaction_detail_sheet.dart';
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

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Selamat Pagi';
    if (hour < 15) return 'Selamat Siang';
    if (hour < 18) return 'Selamat Sore';
    return 'Selamat Malam';
  }

  @override
  Widget build(BuildContext context) {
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
                  '${_getGreeting()}, ${state.userName}',
                  style: RinariTypography.titleLargeOf(context).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  CurrencyFormatter.formatDate(DateTime.now(), pattern: state.dateFormat),
                  style: RinariTypography.bodyMediumOf(context),
                ),
                const SizedBox(height: 16),

                // Core Balance Card
                RinariBalanceCard(
                  totalBalance: state.totalBalance,
                  isMasked: state.isBalanceMasked,
                  onToggleMask: state.toggleBalanceMask,
                  monthlyIncome: state.monthlyIncome,
                  monthlyExpense: state.monthlyExpense,
                  expenseChangePercent: state.expenseChangePercent,
                  currency: state.currencyCode,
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
                                'Catat Pengeluaran Baru',
                                style: RinariTypography.titleMedium.copyWith(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Ketik "Kopi 18k" atau "Makan siang 25rb"...',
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
                  title: 'Dompet & Rekening',
                  actionText: 'Kelola',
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
                  title: 'Aktivitas Terbaru',
                  actionText: 'Lihat Semua Jurnal',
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
                        'Belum ada transaksi tercatat hari ini.',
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
                        ? '${wallet.currency} ••••••'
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
