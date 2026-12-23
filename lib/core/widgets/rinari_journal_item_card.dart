import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../models/category_item.dart';
import '../models/transaction_item.dart';
import '../theme/rinari_colors.dart';
import '../theme/rinari_typography.dart';
import '../utils/currency_formatter.dart';

class RinariJournalItemCard extends StatelessWidget {
  final TransactionItem item;
  final String walletName;
  final VoidCallback onTap;
  final String? currency;

  const RinariJournalItemCard({
    super.key,
    required this.item,
    required this.walletName,
    required this.onTap,
    this.currency,
  });

  @override
  Widget build(BuildContext context) {
    if (item.isNote) {
      return _buildFinancialNoteCard(context);
    }

    final category = CategoryItem.getById(item.categoryId);
    final isExpense = item.type == TransactionType.expense;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: RinariColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: RinariColors.borderOf(context), width: 1.0),
        ),
        child: Row(
          children: [
            // Category Icon Badge
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isExpense ? RinariColors.expenseLight : RinariColors.incomeLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                category.icon,
                size: 20,
                color: isExpense ? RinariColors.expense : RinariColors.income,
              ),
            ),
            const SizedBox(width: 12),

            // Item Description & Metadata
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.description,
                    style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 15),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          category.name,
                          style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text('•', style: TextStyle(color: RinariColors.textTertiary, fontSize: 10)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          walletName,
                          style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text('•', style: TextStyle(color: RinariColors.textTertiary, fontSize: 10)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          CurrencyFormatter.formatTime(
                            item.timestamp,
                            timezoneOffsetMinutes: item.timezoneOffsetMinutes,
                          ),
                          style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Amount
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                CurrencyFormatter.format(item.amount, currency: currency, showSign: true, isExpense: isExpense),
                style: RinariTypography.financialAmount.copyWith(
                  color: isExpense ? RinariColors.expense : RinariColors.income,
                  fontSize: 15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinancialNoteCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final noteColor = isDark ? RinariColors.emerald : RinariColors.note;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: RinariColors.surfaceParchmentOf(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark ? RinariColors.darkBorder : RinariColors.brandAccent.withOpacity(0.25),
            width: 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.edit_note_outlined,
                  size: 16,
                  color: noteColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)?.reflectiveJournalNote ?? 'Catatan Jurnal Reflektif',
                    style: RinariTypography.labelSmall.copyWith(
                      color: noteColor,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  CurrencyFormatter.formatTime(
                    item.timestamp,
                    timezoneOffsetMinutes: item.timezoneOffsetMinutes,
                  ),
                  style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.description,
              style: RinariTypography.bodyLargeOf(context).copyWith(
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
