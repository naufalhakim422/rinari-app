import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/rinari_category_progress_bar.dart';
import '../../core/widgets/rinari_section_header.dart';
import '../../l10n/app_localizations.dart';

class InsightsScreen extends StatefulWidget {
  final RinariState state;

  const InsightsScreen({super.key, required this.state});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  String? _selectedCurrency;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final availableCurrencies = widget.state.activeCurrencies.isNotEmpty
            ? widget.state.activeCurrencies.toList()
            : [widget.state.currencyCode];
        final activeCurrency = (_selectedCurrency != null && availableCurrencies.contains(_selectedCurrency))
            ? _selectedCurrency!
            : (availableCurrencies.contains(widget.state.currencyCode)
                ? widget.state.currencyCode
                : availableCurrencies.first);

        final l10n = AppLocalizations.of(context);
        final categoryMap = widget.state.getCategoryExpenses(activeCurrency);
        final totalExpense = (widget.state.monthlyExpenseByCurrency[activeCurrency] ?? 0).toDouble();
        final totalIncome = (widget.state.monthlyIncomeByCurrency[activeCurrency] ?? 0).toDouble();
        final netSavings = totalIncome - totalExpense;
        final double savingsRate = totalIncome > 0 ? (netSavings / totalIncome) * 100 : 0.0;

        // Sort categories by highest expense
        final sortedEntries = categoryMap.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n?.insightsTitle ?? 'Wawasan & Refleksi Keuangan',
                style: RinariTypography.titleLarge.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                l10n?.insightsSubtitle ?? 'Analisis pengeluaran dan arus kas bulan berjalan.',
                style: RinariTypography.bodyMedium,
              ),
              const SizedBox(height: 16),

              // Reflective Insight Highlight Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceParchment,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RinariColors.brandAccent.withOpacity(0.3), width: 1.0),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.lightbulb_outline, color: RinariColors.brandAccent, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n?.weeklyReflectionTitle ?? 'Refleksi Keuangan Minggu Ini',
                            style: RinariTypography.labelSmall.copyWith(
                              color: RinariColors.brandAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            sortedEntries.isNotEmpty
                                ? (l10n?.reflectionWithData(
                                        CategoryItem.getById(sortedEntries.first.key).name,
                                        savingsRate.clamp(0, 100).toStringAsFixed(0)) ??
                                    'Pengeluaran terbesarmu dialokasikan ke "${CategoryItem.getById(sortedEntries.first.key).name}". Kamu berhasil mempertahankan tingkat tabungan di angka ${savingsRate.clamp(0, 100).toStringAsFixed(0)}%.')
                                : (l10n?.reflectionEmpty ??
                                    'Belum cukup transaksi untuk membentuk pola analisis. Terus catat aktivitas harianmu!'),
                            style: RinariTypography.bodyMediumOf(context).copyWith(
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Currency Selector Chips if Multi-Currency
              if (availableCurrencies.length > 1) ...[
                Wrap(
                  spacing: 8,
                  children: availableCurrencies.map((cur) {
                    final isSel = cur == activeCurrency;
                    return ChoiceChip(
                      label: Text(cur),
                      selected: isSel,
                      onSelected: (val) {
                        if (val) setState(() => _selectedCurrency = cur);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
              ],

              // Arus Kas Ringkas (Cash Flow Overview)
              RinariSectionHeader(
                title: availableCurrencies.length > 1
                    ? (l10n?.cashFlowMonthlyWithCurrency(activeCurrency) ?? 'Arus Kas Bulan Berjalan ($activeCurrency)')
                    : (l10n?.cashFlowMonthly ?? 'Arus Kas Bulan Berjalan'),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: RinariColors.borderOf(context)),
                ),
                child: Column(
                  children: [
                    _buildCashFlowRow(context, l10n?.totalIncome ?? 'Total Pemasukan', totalIncome, RinariColors.income, currency: activeCurrency),
                    Divider(height: 20, color: RinariColors.dividerOf(context)),
                    _buildCashFlowRow(context, l10n?.totalExpense ?? 'Total Pengeluaran', totalExpense, RinariColors.expense, currency: activeCurrency),
                    Divider(height: 20, color: RinariColors.dividerOf(context)),
                    _buildCashFlowRow(
                      context,
                      l10n?.netCashFlow ?? 'Sisa Arus Kas Bersih',
                      netSavings,
                      netSavings >= 0 ? RinariColors.income : RinariColors.expense,
                      isBold: true,
                      currency: activeCurrency,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Komposisi Kategori Pengeluaran
              RinariSectionHeader(
                title: availableCurrencies.length > 1
                    ? (l10n?.expenseCompositionWithCurrency(activeCurrency) ?? 'Distribusi Kategori Pengeluaran ($activeCurrency)')
                    : (l10n?.expenseComposition ?? 'Distribusi Kategori Pengeluaran'),
              ),
              if (sortedEntries.isEmpty)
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
                      l10n?.noExpenseData ?? 'Belum ada data pengeluaran bulan ini.',
                      style: RinariTypography.bodyMediumOf(context),
                    ),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: RinariColors.surfaceOf(context),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: RinariColors.borderOf(context)),
                  ),
                  child: Column(
                    children: sortedEntries.map((entry) {
                      final category = CategoryItem.getById(entry.key);
                      return RinariCategoryProgressBar(
                        category: category,
                        amount: entry.value,
                        totalExpense: totalExpense,
                        currency: activeCurrency,
                      );
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 88),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCashFlowRow(
    BuildContext context,
    String label,
    double amount,
    Color color, {
    bool isBold = false,
    required String currency,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: RinariTypography.bodyMediumOf(context).copyWith(
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
              color: isBold ? RinariColors.textPrimaryOf(context) : RinariColors.textSecondaryOf(context),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            CurrencyFormatter.format(amount, currency: currency),
            style: RinariTypography.financialAmount.copyWith(
              color: color,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              fontSize: isBold ? 16 : 14,
            ),
          ),
        ),
      ],
    );
  }
}
