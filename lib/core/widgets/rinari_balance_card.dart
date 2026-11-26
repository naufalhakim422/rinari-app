import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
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
  final String currency;
  final Map<String, int>? balancesByCurrency;
  final Map<String, int>? monthlyIncomeByCurrency;
  final Map<String, int>? monthlyExpenseByCurrency;

  const RinariBalanceCard({
    super.key,
    required this.totalBalance,
    required this.isMasked,
    required this.onToggleMask,
    required this.monthlyIncome,
    required this.monthlyExpense,
    required this.expenseChangePercent,
    this.currency = 'IDR',
    this.balancesByCurrency,
    this.monthlyIncomeByCurrency,
    this.monthlyExpenseByCurrency,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final symbol = CurrencyFormatter.getSymbol(currency);
    final isMulti = balancesByCurrency != null && balancesByCurrency!.length > 1;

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
                  isMulti
                      ? (l10n?.totalActiveBalanceMulti ?? 'TOTAL SALDO AKTIF (MULTI-MATA UANG)')
                      : (l10n?.totalActiveBalance ?? 'TOTAL SALDO AKTIF'),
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
                        isMasked
                            ? (l10n?.showBalance ?? 'Tampilkan')
                            : (l10n?.hideBalance ?? 'Sembunyikan'),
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

          // Display Balance (Single currency or per-currency list)
          if (!isMulti)
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                isMasked ? '$symbol •••••••••' : CurrencyFormatter.format(totalBalance, currency: currency),
                style: RinariTypography.display.copyWith(
                  color: RinariColors.textPrimaryOf(context),
                  fontWeight: FontWeight.w700,
                ),
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: balancesByCurrency!.entries.map((entry) {
                final cur = entry.key;
                final bal = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        cur,
                        style: RinariTypography.titleMediumOf(context).copyWith(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: RinariColors.textSecondaryOf(context),
                        ),
                      ),
                      Text(
                        isMasked ? '${CurrencyFormatter.getSymbol(cur)} •••••••••' : CurrencyFormatter.format(bal, currency: cur),
                        style: RinariTypography.display.copyWith(
                          color: RinariColors.textPrimaryOf(context),
                          fontWeight: FontWeight.w700,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          const SizedBox(height: 16),

          Divider(height: 1, color: RinariColors.dividerOf(context)),
          const SizedBox(height: 12),

          // Month Stats Row: Income & Expense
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
                            l10n?.income ?? 'Pemasukan',
                            style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (!isMulti)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          isMasked ? '$symbol ••••••' : CurrencyFormatter.format(monthlyIncome, currency: currency),
                          style: RinariTypography.financialAmount.copyWith(
                            color: RinariColors.income,
                            fontSize: 15,
                          ),
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: (monthlyIncomeByCurrency?.entries.where((e) => e.value > 0).toList() ?? []).isEmpty
                            ? (balancesByCurrency != null && balancesByCurrency!.isNotEmpty
                                ? balancesByCurrency!.keys.map((cur) {
                                    return Text(
                                      isMasked ? '${CurrencyFormatter.getSymbol(cur)} ••••••' : CurrencyFormatter.format(0, currency: cur),
                                      style: RinariTypography.financialAmount.copyWith(
                                        color: RinariColors.income,
                                        fontSize: 14,
                                      ),
                                    );
                                  }).toList()
                                : [
                                    Text(
                                      isMasked ? '$symbol ••••••' : CurrencyFormatter.format(0, currency: currency),
                                      style: RinariTypography.financialAmount.copyWith(
                                        color: RinariColors.income,
                                        fontSize: 14,
                                      ),
                                    )
                                  ])
                            : monthlyIncomeByCurrency!.entries.where((e) => e.value > 0).map((e) {
                                return Text(
                                  isMasked ? '${CurrencyFormatter.getSymbol(e.key)} ••••••' : CurrencyFormatter.format(e.value, currency: e.key),
                                  style: RinariTypography.financialAmount.copyWith(
                                    color: RinariColors.income,
                                    fontSize: 14,
                                  ),
                                );
                              }).toList(),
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
                            l10n?.expense ?? 'Pengeluaran',
                            style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (!isMulti)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          isMasked ? '$symbol ••••••' : CurrencyFormatter.format(monthlyExpense, currency: currency),
                          style: RinariTypography.financialAmount.copyWith(
                            color: RinariColors.expense,
                            fontSize: 15,
                          ),
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: (monthlyExpenseByCurrency?.entries.where((e) => e.value > 0).toList() ?? []).isEmpty
                            ? (balancesByCurrency != null && balancesByCurrency!.isNotEmpty
                                ? balancesByCurrency!.keys.map((cur) {
                                    return Text(
                                      isMasked ? '${CurrencyFormatter.getSymbol(cur)} ••••••' : CurrencyFormatter.format(0, currency: cur),
                                      style: RinariTypography.financialAmount.copyWith(
                                        color: RinariColors.expense,
                                        fontSize: 14,
                                      ),
                                    );
                                  }).toList()
                                : [
                                    Text(
                                      isMasked ? '$symbol ••••••' : CurrencyFormatter.format(0, currency: currency),
                                      style: RinariTypography.financialAmount.copyWith(
                                        color: RinariColors.expense,
                                        fontSize: 14,
                                      ),
                                    )
                                  ])
                            : monthlyExpenseByCurrency!.entries.where((e) => e.value > 0).map((e) {
                                return Text(
                                  isMasked ? '${CurrencyFormatter.getSymbol(e.key)} ••••••' : CurrencyFormatter.format(e.value, currency: e.key),
                                  style: RinariTypography.financialAmount.copyWith(
                                    color: RinariColors.expense,
                                    fontSize: 14,
                                  ),
                                );
                              }).toList(),
                      ),
                  ],
                ),
              ),
            ],
          ),

          if (!isMulti && expenseChangePercent != 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: expenseChangePercent > 0
                    ? RinariColors.expenseLight
                    : RinariColors.emeraldLight,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    expenseChangePercent > 0 ? Icons.trending_up : Icons.trending_down,
                    size: 14,
                    color: expenseChangePercent > 0 ? RinariColors.expense : RinariColors.emerald,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${expenseChangePercent.abs().toStringAsFixed(1)}% ${expenseChangePercent > 0 ? "lebih tinggi" : "lebih hemat"} dibanding bulan lalu',
                      overflow: TextOverflow.ellipsis,
                      style: RinariTypography.labelSmall.copyWith(
                        color: expenseChangePercent > 0 ? RinariColors.expense : RinariColors.emerald,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
