import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/rinari_category_progress_bar.dart';
import '../../core/widgets/rinari_section_header.dart';

class InsightsScreen extends StatelessWidget {
  final RinariState state;

  const InsightsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final categoryMap = state.categoryExpenses;
        final totalExpense = state.monthlyExpense;
        final totalIncome = state.monthlyIncome;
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
                'Wawasan & Refleksi Keuangan',
                style: RinariTypography.titleLarge.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Analisis pengeluaran dan arus kas bulan berjalan.',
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
                            'Refleksi Keuangan Minggu Ini',
                            style: RinariTypography.labelSmall.copyWith(
                              color: RinariColors.brandAccent,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            sortedEntries.isNotEmpty
                                ? 'Pengeluaran terbesarmu dialokasikan ke "${CategoryItem.getById(sortedEntries.first.key).name}". Kamu berhasil mempertahankan tingkat tabungan di angka ${savingsRate.clamp(0, 100).toStringAsFixed(0)}%.'
                                : 'Belum cukup transaksi untuk membentuk pola analisis. Terus catat aktivitas harianmu!',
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

              // Arus Kas Ringkas (Cash Flow Overview)
              const RinariSectionHeader(title: 'Arus Kas Bulan Berjalan'),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: RinariColors.borderOf(context)),
                ),
                child: Column(
                  children: [
                    _buildCashFlowRow(context, 'Total Pemasukan', totalIncome, RinariColors.income),
                    Divider(height: 20, color: RinariColors.dividerOf(context)),
                    _buildCashFlowRow(context, 'Total Pengeluaran', totalExpense, RinariColors.expense),
                    Divider(height: 20, color: RinariColors.dividerOf(context)),
                    _buildCashFlowRow(
                      context,
                      'Sisa Arus Kas Bersih',
                      netSavings,
                      netSavings >= 0 ? RinariColors.income : RinariColors.expense,
                      isBold: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Komposisi Kategori Pengeluaran
              const RinariSectionHeader(title: 'Distribusi Kategori Pengeluaran'),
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
                      'Belum ada data pengeluaran bulan ini.',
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

  Widget _buildCashFlowRow(BuildContext context, String label, double amount, Color color, {bool isBold = false}) {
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
            CurrencyFormatter.format(amount),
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
