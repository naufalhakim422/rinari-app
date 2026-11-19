import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/widgets/rinari_sync_pill.dart';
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

  void _showSyncStatusDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(widget.state.syncStatus.icon, color: widget.state.syncStatus.color, size: 22),
            const SizedBox(width: 8),
            const Text('Status Sinkronisasi', style: RinariTypography.titleMedium),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Status saat ini: ${widget.state.syncStatus.label}',
              style: RinariTypography.bodyLarge.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'RINARI dirancang Offline-First. Seluruh pencatatan langsung tersimpan di penyimpanan perangkat dan disinkronkan otomatis saat ada koneksi.',
              style: RinariTypography.bodyMedium,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () {
                widget.state.cycleSyncStatus();
                Navigator.pop(ctx);
              },
              child: const Text('Simulasikan Ganti Status Jaringan'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup', style: TextStyle(color: RinariColors.brandPrimary)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeJournal = widget.state.journals.firstWhere(
      (j) => j.id == widget.state.activeJournalId,
      orElse: () => widget.state.journals.first,
    );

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
                    Icon(activeJournal.icon, size: 12, color: RinariColors.textSecondaryOf(context)),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        activeJournal.name,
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
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: RinariSyncPill(
              status: widget.state.syncStatus,
              onTap: _showSyncStatusDialog,
            ),
          ),
        ],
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
          ProfileScreen(state: widget.state),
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
                _buildNavItem(0, Icons.home_outlined, Icons.home, 'Home'),
                _buildNavItem(1, Icons.menu_book_outlined, Icons.menu_book, 'Journal'),
                
                // Prominent Center Quick Capture Button
                _buildCenterActionButton(),

                _buildNavItem(2, Icons.insights_outlined, Icons.insights, 'Insights'),
                _buildNavItem(3, Icons.person_outline, Icons.person, 'Profile'),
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
