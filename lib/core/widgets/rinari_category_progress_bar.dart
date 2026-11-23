import 'package:flutter/material.dart';
import '../models/category_item.dart';
import '../theme/rinari_colors.dart';
import '../theme/rinari_typography.dart';
import '../utils/currency_formatter.dart';

class RinariCategoryProgressBar extends StatelessWidget {
  final CategoryItem category;
  final double amount;
  final double totalExpense;
  final String currency;

  const RinariCategoryProgressBar({
    super.key,
    required this.category,
    required this.amount,
    required this.totalExpense,
    this.currency = 'IDR',
  });

  @override
  Widget build(BuildContext context) {
    final double percentage = totalExpense > 0 ? (amount / totalExpense) : 0.0;
    final int percentInt = (percentage * 100).round();

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              Icon(category.icon, size: 16, color: RinariColors.textSecondaryOf(context)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category.name,
                  style: RinariTypography.bodyMediumOf(context).copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '$percentInt%',
                style: RinariTypography.labelSmallOf(context).copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.format(amount, currency: currency),
                style: RinariTypography.financialAmount.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: RinariColors.textPrimaryOf(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: RinariColors.surfaceVariantOf(context),
              valueColor: AlwaysStoppedAnimation<Color>(
                Theme.of(context).brightness == Brightness.dark
                    ? RinariColors.emerald
                    : RinariColors.brandPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
