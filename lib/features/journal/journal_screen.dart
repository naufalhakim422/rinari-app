import 'package:flutter/material.dart';
import '../../core/models/category_item.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/widgets/rinari_empty_state.dart';
import '../../core/widgets/rinari_journal_item_card.dart';
import '../../l10n/app_localizations.dart';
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

  void _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 2),
      initialDateRange: widget.state.customDateRange ??
          DateTimeRange(start: now.subtract(const Duration(days: 7)), end: now),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: RinariColors.brandPrimary,
                  onPrimary: RinariColors.textInverse,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      widget.state.setPeriodFilter(JournalPeriodFilter.custom, customRange: picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final grouped = widget.state.groupedTransactions;
        final hasFilters = widget.state.searchQuery.isNotEmpty ||
            widget.state.selectedTypeFilter != null ||
            widget.state.selectedCategoryFilter != null ||
            widget.state.selectedWalletFilter != null ||
            widget.state.selectedPeriodFilter != JournalPeriodFilter.allTime;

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
                      hintText: l10n?.searchHint ?? 'Cari catatan, nominal, atau nama...',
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

                  // Horizontal Filter Chips: Type
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          context: context,
                          label: l10n?.filterAll ?? 'Semua',
                          isSelected: widget.state.selectedTypeFilter == null,
                          onTap: () => widget.state.setTypeFilter(null),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: l10n?.filterExpense ?? 'Pengeluaran',
                          isSelected: widget.state.selectedTypeFilter == TransactionType.expense,
                          onTap: () => widget.state.setTypeFilter(TransactionType.expense),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: l10n?.filterIncome ?? 'Pemasukan',
                          isSelected: widget.state.selectedTypeFilter == TransactionType.income,
                          onTap: () => widget.state.setTypeFilter(TransactionType.income),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: l10n?.filterNote ?? 'Catatan Refleksi',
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
                                    l10n?.filterReset ?? 'Reset',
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
                  const SizedBox(height: 6),

                  // Horizontal Filter Chips: Period
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip(
                          context: context,
                          label: l10n?.periodAllTime ?? 'Semua Waktu',
                          isSelected: widget.state.selectedPeriodFilter == JournalPeriodFilter.allTime,
                          onTap: () => widget.state.setPeriodFilter(JournalPeriodFilter.allTime),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: l10n?.periodToday ?? 'Hari Ini',
                          isSelected: widget.state.selectedPeriodFilter == JournalPeriodFilter.today,
                          onTap: () => widget.state.setPeriodFilter(JournalPeriodFilter.today),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: l10n?.period7Days ?? '7 Hari',
                          isSelected: widget.state.selectedPeriodFilter == JournalPeriodFilter.last7Days,
                          onTap: () => widget.state.setPeriodFilter(JournalPeriodFilter.last7Days),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: l10n?.periodThisMonth ?? 'Bulan Ini',
                          isSelected: widget.state.selectedPeriodFilter == JournalPeriodFilter.thisMonth,
                          onTap: () => widget.state.setPeriodFilter(JournalPeriodFilter.thisMonth),
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          context: context,
                          label: widget.state.selectedPeriodFilter == JournalPeriodFilter.custom && widget.state.customDateRange != null
                              ? '${widget.state.customDateRange!.start.day}/${widget.state.customDateRange!.start.month} - ${widget.state.customDateRange!.end.day}/${widget.state.customDateRange!.end.month}'
                              : (l10n?.periodCustom ?? 'Pilih Tanggal'),
                          isSelected: widget.state.selectedPeriodFilter == JournalPeriodFilter.custom,
                          onTap: _pickCustomDateRange,
                        ),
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
                      title: l10n?.emptyJournalTitle ?? 'Tidak Ada Transaksi',
                      message: hasFilters
                          ? (l10n?.emptyJournalFiltered ?? 'Tidak ditemukan catatan dengan filter yang dipilih. Coba reset filter.')
                          : (l10n?.emptyJournalMessage ?? 'Belum ada catatan jurnal. Mulai dengan satu kalimat singkat.'),
                      buttonText: hasFilters
                          ? (l10n?.filterReset ?? 'Reset Filter')
                          : (l10n?.emptyJournalRecordNow ?? 'Catat Sekarang'),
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
                        final subtotalsByCurrency = widget.state.getDailySubtotalsByCurrency(dateKey);

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Daily Group Header
                            _buildDailyHeader(context, dateKey, subtotalsByCurrency),
                            const SizedBox(height: 6),

                            // Items for this day
                            ...items.map((item) {
                              final walletName = widget.state.getWalletName(item.walletId);

                              return RinariJournalItemCard(
                                item: item,
                                walletName: walletName,
                                currency: widget.state.getWalletCurrency(item.walletId),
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

  Widget _buildDailyHeader(
    BuildContext context,
    DateTime date,
    Map<String, ({int income, int expense})> subtotalsByCurrency,
  ) {
    final l10n = AppLocalizations.of(context);
    final activeEntries = subtotalsByCurrency.entries
        .where((e) => e.value.income > 0 || e.value.expense > 0)
        .toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              CurrencyFormatter.formatRelativeDay(
                date,
                pattern: widget.state.dateFormat,
                locale: widget.state.currentLocale.languageCode,
                todayLabel: l10n?.today,
                yesterdayLabel: l10n?.yesterday,
              ),
              style: RinariTypography.titleMediumOf(context).copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: activeEntries.isEmpty
                ? const [SizedBox.shrink()]
                : activeEntries.map((entry) {
                    final cur = entry.key;
                    final inc = entry.value.income;
                    final exp = entry.value.expense;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (inc > 0) ...[
                          Text(
                            '+${CurrencyFormatter.format(inc, currency: cur)}',
                            style: RinariTypography.labelSmall.copyWith(
                              color: RinariColors.income,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (exp > 0)
                          Text(
                            '-${CurrencyFormatter.format(exp, currency: cur)}',
                            style: RinariTypography.labelSmall.copyWith(
                              color: RinariColors.expense,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    );
                  }).toList(),
          ),
        ],
      ),
    );
  }
}
