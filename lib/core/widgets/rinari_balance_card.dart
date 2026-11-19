import 'package:flutter/material.dart';
import '../theme/rinari_colors.dart';
import '../theme/rinari_typography.dart';
import '../utils/currency_formatter.dart';

class RinariBalanceCard extends StatelessWidget {
  final double totalBalance;
  final bool isMasked;
  final VoidCallback onToggleMask;
  final double monthlyIncome;
  final double monthlyExpense;
  final double expenseChangePercent;

  const RinariBalanceCard({
    super.key,
    required this.totalBalance,
    required this.isMasked,
    required this.onToggleMask,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.expenseChangePercent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: RinariColors.surfaceOf(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RinariColors.borderOf(context), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: RinariColors.cardShadowOf(context),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Label & Eye Toggle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'TOTAL SALDO AKTIF',
                  style: RinariTypography.labelSmall.copyWith(
                    letterSpacing: 0.8,
                    color: RinariColors.textSecondaryOf(context),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: onToggleMask,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isMasked ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        size: 16,
                        color: RinariColors.textSecondaryOf(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isMasked ? 'Tampilkan' : 'Sembunyikan',
                        style: RinariTypography.labelSmall.copyWith(
                          color: RinariColors.textSecondaryOf(context),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Big Display Balance
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              isMasked ? 'Rp •••••••••' : CurrencyFormatter.format(totalBalance),
              style: RinariTypography.display.copyWith(
                color: RinariColors.textPrimaryOf(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),

          Divider(height: 1, color: RinariColors.dividerOf(context)),
          const SizedBox(height: 14),

          // Monthly In & Out Row
          Row(
            children: [
              // Income
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.arrow_downward, size: 13, color: RinariColors.income),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Pemasukan',
                            style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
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
                        isMasked ? 'Rp ••••••' : CurrencyFormatter.format(monthlyIncome),
                        style: RinariTypography.financialAmount.copyWith(
                          color: RinariColors.income,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                height: 32,
                width: 1,
                color: RinariColors.dividerOf(context),
                margin: const EdgeInsets.symmetric(horizontal: 12),
              ),

              // Expense
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.arrow_upward, size: 13, color: RinariColors.expense),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'Pengeluaran',
                            style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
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
                        isMasked ? 'Rp ••••••' : CurrencyFormatter.format(monthlyExpense),
                        style: RinariTypography.financialAmount.copyWith(
                          color: RinariColors.expense,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
