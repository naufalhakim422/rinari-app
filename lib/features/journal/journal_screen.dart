import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/rinari_empty_state.dart';
import '../../core/widgets/rinari_journal_item_card.dart';
import 'transaction_detail_sheet.dart';

class JournalScreen extends StatefulWidget {
  final RinariState state;
  final VoidCallback onOpenQuickCapture;

  const JournalScreen({
    super.key,
    required this.state,
    required this.onOpenQuickCapture,
  });

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final grouped = widget.state.groupedTransactions;
        final hasFilters = widget.state.searchQuery.isNotEmpty ||
            widget.state.selectedTypeFilter != null ||
            widget.state.selectedCategoryFilter != null ||
            widget.state.selectedWalletFilter != null;

        return Column(
          children: [
            // Top Search & Filter Bar
            Container(
              color: RinariColors.backgroundOf(context),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Column(
                children: [
                  // Search Input
                  TextField(
                    controller: _searchController,
                    onChanged: (val) => widget.state.setSearchQuery(val),
                    decoration: InputDecoration(
                      hintText: 'Cari catatan, nominal, atau nama...',
                      prefixIcon: Icon(Icons.search, size: 20, color: RinariColors.textSecondaryOf(context)),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                widget.state.setSearchQuery('');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: RinariColors.surfaceOf(context),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Horizontal Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          context: context,
                          label: 'Semua',
                          isSelected: widget.state.selectedTypeFilter == null,
                          onTap: () => widget.state.setTypeFilter(null),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: 'Pengeluaran',
                          isSelected: widget.state.selectedTypeFilter == TransactionType.expense,
                          onTap: () => widget.state.setTypeFilter(TransactionType.expense),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: 'Pemasukan',
                          isSelected: widget.state.selectedTypeFilter == TransactionType.income,
                          onTap: () => widget.state.setTypeFilter(TransactionType.income),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: 'Catatan Refleksi',
                          isSelected: widget.state.selectedTypeFilter == TransactionType.note,
                          onTap: () => widget.state.setTypeFilter(TransactionType.note),
                        ),
                        if (hasFilters) ...[
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () {
                              _searchController.clear();
                              widget.state.resetFilters();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                              decoration: BoxDecoration(
                                color: RinariColors.expenseLight,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.close, size: 12, color: RinariColors.expense),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Reset',
                                    style: RinariTypography.labelSmall.copyWith(color: RinariColors.expense),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Divider(height: 1, color: RinariColors.dividerOf(context)),

            // Timeline List View
            Expanded(
              child: grouped.isEmpty
                  ? RinariEmptyState(
                      icon: Icons.search_off_outlined,
                      title: 'Tidak Ada Transaksi',
                      message: hasFilters
                          ? 'Tidak ditemukan catatan dengan filter yang dipilih. Coba reset filter.'
                          : 'Belum ada catatan jurnal. Mulai dengan satu kalimat singkat.',
                      buttonText: hasFilters ? 'Reset Filter' : 'Catat Sekarang',
                      onButtonTap: hasFilters
                          ? () {
                              _searchController.clear();
                              widget.state.resetFilters();
                            }
                          : widget.onOpenQuickCapture,
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                      itemCount: grouped.keys.length,
                      itemBuilder: (context, index) {
                        final dateKey = grouped.keys.elementAt(index);
                        final items = grouped[dateKey]!;
                        final subtotal = widget.state.getDailySubtotal(dateKey);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Daily Group Header
                            _buildDailyHeader(context, dateKey, subtotal.income, subtotal.expense),
                            const SizedBox(height: 6),

                            // Items for this day
                            ...items.map((item) {
                              final wallet = widget.state.wallets.firstWhere(
                                (w) => w.id == item.walletId,
                                orElse: () => widget.state.wallets.first,
                              );

                              return RinariJournalItemCard(
                                item: item,
                                walletName: wallet.name,
                                onTap: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => TransactionDetailSheet(
                                      item: item,
                                      state: widget.state,
                                    ),
                                  );
                                },
                              );
                            }),
                            const SizedBox(height: 12),
                          ],
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFilterChip({
    required BuildContext context,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selectedBg = isDark ? RinariColors.emerald : RinariColors.brandPrimary;
    final selectedText = isDark ? RinariColors.darkBackground : RinariColors.textInverse;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? selectedBg : RinariColors.surfaceOf(context),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? selectedBg : RinariColors.borderOf(context),
            width: 1.0,
          ),
        ),
        child: Text(
          label,
          style: RinariTypography.labelSmall.copyWith(
            color: isSelected ? selectedText : RinariColors.textPrimaryOf(context),
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildDailyHeader(BuildContext context, DateTime date, double dailyIncome, double dailyExpense) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              CurrencyFormatter.formatRelativeDay(date, pattern: widget.state.dateFormat),
              style: RinariTypography.titleMediumOf(context).copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dailyIncome > 0) ...[
                Text(
                  '+${CurrencyFormatter.format(dailyIncome)}',
                  style: RinariTypography.labelSmall.copyWith(
                    color: RinariColors.income,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              if (dailyExpense > 0)
                Text(
                  '-${CurrencyFormatter.format(dailyExpense)}',
                  style: RinariTypography.labelSmall.copyWith(
                    color: RinariColors.expense,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
