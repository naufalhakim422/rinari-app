import 'package:flutter/material.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import 'reminder_setting_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final RinariState state;

  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _selectedCurrency = 'IDR (Rp)';
  String _selectedLanguage = 'Bahasa Indonesia';
  String _selectedDateFormat = 'dd MMMM yyyy';

  void _openReminderSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const ReminderSettingSheet(),
    );
  }

  void _showExportDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Ekspor Data Transaksi', style: RinariTypography.titleMedium),
        content: Text(
          'Seluruh catatan jurnal akan diekspor dalam format file CSV lokal.',
          style: RinariTypography.bodyMediumOf(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: const Text('Simulasi: File "rinari_export.csv" berhasil diunduh'),
                  backgroundColor: Theme.of(context).brightness == Brightness.dark
                      ? RinariColors.emerald
                      : RinariColors.brandPrimary,
                ),
              );
            },
            child: const Text('Ekspor CSV'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAccount() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Akun & Seluruh Data?', style: RinariTypography.titleMedium),
        content: Text(
          'Sesuai prinsip Privasi Prioritas, seluruh data jurnal, dompet, dan profil akan dihapus permanen dari perangkat ini.',
          style: RinariTypography.bodyMediumOf(context),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Simulasi: Seluruh data lokal telah dibersihkan'),
                  backgroundColor: RinariColors.expense,
                ),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: RinariColors.expense),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        children: [
          // Section: Personalisasi
          _buildSectionHeader('PERSONALISASI'),
          _buildSettingTile(
            title: 'Mata Uang Acuan',
            subtitle: _selectedCurrency,
            icon: Icons.currency_exchange,
            onTap: () {
              _showPicker('Pilih Mata Uang', ['IDR (Rp)', 'USD (\$)', 'EUR (€)', 'SGD (S\$)'], _selectedCurrency, (val) {
                setState(() => _selectedCurrency = val);
              });
            },
          ),
          _buildSettingTile(
            title: 'Bahasa Aplikasi',
            subtitle: _selectedLanguage,
            icon: Icons.language,
            onTap: () {
              _showPicker('Pilih Bahasa', ['Bahasa Indonesia', 'English', 'Melayu', '日本語'], _selectedLanguage, (val) {
                setState(() => _selectedLanguage = val);
              });
            },
          ),
          _buildSettingTile(
            title: 'Format Tanggal',
            subtitle: _selectedDateFormat,
            icon: Icons.calendar_today_outlined,
            onTap: () {
              _showPicker('Format Tanggal', ['dd MMMM yyyy', 'yyyy-MM-dd', 'MM/dd/yyyy'], _selectedDateFormat, (val) {
                setState(() => _selectedDateFormat = val);
              });
            },
          ),
          const SizedBox(height: 20),

          // Section: Notifikasi & Rutinitas
          _buildSectionHeader('PENGINGAT & RUTINITAS'),
          _buildSettingTile(
            title: 'Pengingat Jurnal Harian',
            subtitle: 'Setiap hari pukul 20:00',
            icon: Icons.notifications_none,
            onTap: _openReminderSheet,
          ),
          const SizedBox(height: 20),

          // Section: Data & Privasi
          _buildSectionHeader('DATA & PRIVASI'),
          _buildSettingTile(
            title: 'Ekspor Data Jurnal (CSV)',
            subtitle: 'Unduh seluruh riwayat pembukuan',
            icon: Icons.download_outlined,
            onTap: _showExportDialog,
          ),
          _buildSettingTile(
            title: 'Hapus Seluruh Data',
            subtitle: 'Bersihkan seluruh data transaksi dan akun',
            icon: Icons.delete_forever_outlined,
            textColor: RinariColors.expense,
            onTap: _confirmDeleteAccount,
          ),
          const SizedBox(height: 20),

          // Section: Tentang Aplikasi
          _buildSectionHeader('TENTANG RINARI'),
          _buildSettingTile(
            title: 'Versi Aplikasi',
            subtitle: '1.0.0 (Prototype Build 2026.11)',
            icon: Icons.info_outline,
            onTap: null,
          ),
          _buildSettingTile(
            title: 'Kebijakan Privasi & Ketentuan',
            subtitle: 'Privacy-First: Data finansialmu adalah milikmu 100%',
            icon: Icons.security_outlined,
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('RINARI tidak pernah menjual atau membagikan data keuangan pengguna.')),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: RinariTypography.labelSmall.copyWith(letterSpacing: 0.8),
      ),
    );
  }

  Widget _buildSettingTile({
    required String title,
    required String subtitle,
    required IconData icon,
    VoidCallback? onTap,
    Color? textColor,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final defaultIconColor = isDark ? RinariColors.emerald : RinariColors.brandPrimary;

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
          leading: Icon(icon, color: textColor ?? defaultIconColor, size: 20),
          title: Text(
            title,
            style: RinariTypography.titleMediumOf(context).copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: textColor ?? RinariColors.textPrimaryOf(context),
            ),
          ),
          subtitle: Text(
            subtitle,
            style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
          ),
          trailing: onTap != null
              ? const Icon(Icons.chevron_right, size: 18, color: RinariColors.textTertiary)
              : null,
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  void _showPicker(String title, List<String> options, String current, ValueChanged<String> onSelect) {
    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 12),
            ...options.map((opt) {
              return ListTile(
                title: Text(opt, style: RinariTypography.bodyLargeOf(context)),
                trailing: opt == current ? const Icon(Icons.check, color: RinariColors.brandPrimary) : null,
                onTap: () {
                  onSelect(opt);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}
