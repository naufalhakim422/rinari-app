import 'package:flutter/material.dart';
import '../models/category_item.dart';
import '../theme/rinari_colors.dart';
import '../theme/rinari_typography.dart';
import '../utils/currency_formatter.dart';

class RinariCategoryProgressBar extends StatelessWidget {
  final CategoryItem category;
  final double amount;
  final double totalExpense;

  const RinariCategoryProgressBar({
    super.key,
    required this.category,
    required this.amount,
    required this.totalExpense,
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
              Icon(category.icon, size: 16, color: RinariColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  category.name,
                  style: RinariTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w500,
                    color: RinariColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '$percentInt%',
                style: RinariTypography.labelSmall.copyWith(
                  color: RinariColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CurrencyFormatter.format(amount),
                style: RinariTypography.financialAmount.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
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
              backgroundColor: RinariColors.surfaceVariant,
              valueColor: const AlwaysStoppedAnimation<Color>(RinariColors.brandPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
