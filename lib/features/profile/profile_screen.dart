import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../journals/journal_management_screen.dart';
import '../wallets/wallets_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  final RinariState state;

  const ProfileScreen({super.key, required this.state});

  void _showPremiumModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: RinariColors.surfaceOf(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: RinariColors.borderOf(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: RinariColors.brandAccent.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.star, color: RinariColors.brandAccent, size: 20),
                ),
                const SizedBox(width: 10),
                Text('RINARI Premium', style: RinariTypography.titleLarge.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Bebas iklan, dompet dan jurnal tanpa batas, asisten wawasan AI, serta ekspor PDF resmi.',
              style: RinariTypography.bodyMedium,
            ),
            const SizedBox(height: 16),

            _buildBenefitItem('100% Bebas Iklan selamanya'),
            _buildBenefitItem('Dompet & Konteks Jurnal Tanpa Batas'),
            _buildBenefitItem('Asisten Refleksi Finansial Berbasis AI'),
            _buildBenefitItem('Ekspor Laporan PDF & Excel XLSX Siap Cetak'),
            _buildBenefitItem('Multi-Currency & Konversi Valuta Asing'),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: RinariColors.surfaceVariantOf(context),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: RinariColors.borderOf(context)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Paket Tahunan (Hemat 35%)', style: RinariTypography.labelSmall),
                      Text('Rp 149.000 / tahun', style: RinariTypography.financialAmount.copyWith(fontSize: 16)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: RinariColors.brandPrimary,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text('TERBAIK', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Simulasi Prototype: Permintaan langganan diterima'),
                      backgroundColor: RinariColors.brandPrimary,
                    ),
                  );
                },
                child: const Text('Coba 7 Hari Gratis'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefitItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, color: RinariColors.income, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: RinariTypography.bodyMedium)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Profile Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: RinariColors.surfaceOf(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: RinariColors.borderOf(context)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: RinariColors.brandPrimaryLight,
                  child: const Text(
                    'DP',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: RinariColors.brandPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dimas Pratama',
                        style: RinariTypography.titleMedium.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Akun Tamu (Penyimpanan Lokal)',
                        style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: RinariColors.surfaceVariant,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'FREE TIER',
                    style: RinariTypography.labelSmall.copyWith(fontSize: 10),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Upgrade to Premium Banner
          InkWell(
            onTap: () => _showPremiumModal(context),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: RinariColors.surfaceParchment,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: RinariColors.brandAccent.withOpacity(0.35)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.star, color: RinariColors.brandAccent, size: 28),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tingkatkan ke RINARI Premium',
                          style: RinariTypography.titleMedium.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: RinariColors.brandAccent,
                          ),
                        ),
                        Text(
                          'Bebas iklan, analisis kebiasaan AI, & multi-jurnal.',
                          style: RinariTypography.bodyMedium.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, size: 14, color: RinariColors.brandAccent),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Menu Sections
          _buildMenuSectionTitle('STRUKTUR FINANSIAL'),
          _buildMenuItem(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Dompet & Sumber Dana',
            subtitle: '${state.activeWallets.length} dompet aktif terdaftar',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => WalletsScreen(state: state)),
              );
            },
          ),
          _buildMenuItem(
            icon: Icons.menu_book_outlined,
            title: 'Konteks Jurnal',
            subtitle: 'Jurnal aktif: ${state.journals.firstWhere((j) => j.id == state.activeJournalId).name}',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => JournalManagementScreen(state: state)),
              );
            },
          ),
          const SizedBox(height: 20),

          _buildMenuSectionTitle('PREFERENSI APLIKASI'),
          _buildMenuItem(
            icon: Icons.tune_outlined,
            title: 'Pengaturan & Personalisasi',
            subtitle: 'Mata uang, bahasa, pengingat, dan ekspor',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SettingsScreen(state: state)),
              );
            },
          ),
          const SizedBox(height: 88),
        ],
      ),
    );
  }

  Widget _buildMenuSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(title, style: RinariTypography.labelSmall.copyWith(letterSpacing: 0.8)),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Builder(
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final iconColor = isDark ? RinariColors.emerald : RinariColors.brandPrimary;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          decoration: BoxDecoration(
            color: RinariColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RinariColors.borderOf(context), width: 1.0),
          ),
          child: Material(
            color: Colors.transparent,
            child: ListTile(
              leading: Icon(icon, color: iconColor, size: 22),
              title: Text(
                title,
                style: RinariTypography.titleMediumOf(context).copyWith(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: Text(subtitle, style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, size: 18, color: RinariColors.textTertiary),
              onTap: onTap,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
        );
      },
    );
  }
}
