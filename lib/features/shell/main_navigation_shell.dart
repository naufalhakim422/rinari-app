import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../l10n/app_localizations.dart';
import '../home/home_screen.dart';
import '../journal/journal_screen.dart';
import '../insights/insights_screen.dart';
import '../profile/profile_screen.dart';
import '../quick_capture/quick_capture_sheet.dart';

class MainNavigationShell extends StatefulWidget {
  final RinariState state;

  const MainNavigationShell({super.key, required this.state});

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  int _currentIndex = 0;

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _openQuickCapture() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => QuickCaptureSheet(state: widget.state),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final activeJournal = widget.state.activeJournal;
    final journalName = activeJournal?.name ?? (l10n?.noJournal ?? 'Tanpa Jurnal');
    final journalIcon = activeJournal?.icon ?? Icons.book_outlined;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            // Logo / App Name
            Text(
              'RINARI',
              style: RinariTypography.titleLarge.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: RinariColors.brandPrimary,
              ),
            ),
            const SizedBox(width: 8),
            // Active Journal Context Tag
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceVariantOf(context),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: RinariColors.borderOf(context), width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(journalIcon, size: 12, color: RinariColors.textSecondaryOf(context)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        journalName,
                        style: RinariTypography.labelSmallOf(context).copyWith(fontSize: 10),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            state: widget.state,
            onNavigateToJournal: () => _onTabSelected(1),
            onOpenQuickCapture: _openQuickCapture,
          ),
          JournalScreen(
            state: widget.state,
            onOpenQuickCapture: _openQuickCapture,
          ),
          InsightsScreen(state: widget.state),
          ProfileScreen(
            state: widget.state,
            onNavigateToJournal: () => _onTabSelected(1),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: RinariColors.surfaceOf(context),
          border: Border(top: BorderSide(color: RinariColors.borderOf(context), width: 1.0)),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildNavItem(0, Icons.home_outlined, Icons.home, l10n?.navHome ?? 'Home'),
                _buildNavItem(1, Icons.menu_book_outlined, Icons.menu_book, l10n?.navJournal ?? 'Journal'),
                
                // Prominent Center Quick Capture Button
                _buildCenterActionButton(),

                _buildNavItem(2, Icons.insights_outlined, Icons.insights, l10n?.navInsights ?? 'Insights'),
                _buildNavItem(3, Icons.person_outline, Icons.person, l10n?.navProfile ?? 'Profile'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData unselectedIcon, IconData selectedIcon, String label) {
    final isSelected = _currentIndex == index;
    final activeColor = Theme.of(context).brightness == Brightness.dark
        ? RinariColors.emerald
        : RinariColors.brandPrimary;
    final inactiveColor = RinariColors.textSecondaryOf(context);

    return InkWell(
      onTap: () => _onTabSelected(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? selectedIcon : unselectedIcon,
              size: 22,
              color: isSelected ? activeColor : inactiveColor,
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: RinariTypography.labelSmall.copyWith(
                color: isSelected ? activeColor : inactiveColor,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterActionButton() {
    final ctaColor = Theme.of(context).brightness == Brightness.dark
        ? RinariColors.emerald
        : RinariColors.brandPrimary;

    return GestureDetector(
      onTap: _openQuickCapture,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: ctaColor,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: ctaColor.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Icon(
          Icons.add,
          color: Theme.of(context).brightness == Brightness.dark
              ? RinariColors.darkBackground
              : RinariColors.textInverse,
          size: 26,
        ),
      ),
    );
  }
}
