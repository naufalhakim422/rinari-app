import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/widgets/rinari_avatar.dart';
import 'reminder_setting_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final RinariState state;

  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  void _openReminderSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReminderSettingSheet(state: widget.state),
    );
  }

  void _showThemePicker() {
    final current = widget.state.themeMode;
    final options = [
      (ThemeMode.system, 'Mengikuti Sistem', 'Tema otomatis menyesuaikan pengaturan perangkat'),
      (ThemeMode.light, 'Terang (Light Mode)', 'Latar bersih #FAF9F6 dengan tinta gelap'),
      (ThemeMode.dark, 'Gelap (OLED Dark Mode)', 'Latar hitam pekat #0D0D0F ramah baterai OLED'),
    ];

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
            Text('Mode Tampilan', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 12),
            ...options.map((opt) {
              final isSelected = opt.$1 == current;
              return ListTile(
                title: Text(opt.$2, style: RinariTypography.bodyLargeOf(context)),
                subtitle: Text(opt.$3, style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12)),
                trailing: isSelected
                    ? const Icon(Icons.check, color: RinariColors.emerald)
                    : null,
                onTap: () {
                  widget.state.setThemeMode(opt.$1);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showDateFormatPicker() {
    final current = widget.state.dateFormat;
    final options = [
      ('dd/MM/yyyy', 'Contoh: 19/11/2026 (Standar Indonesia)'),
      ('MM/dd/yyyy', 'Contoh: 11/19/2026 (Standar US)'),
      ('dd MMM yyyy', 'Contoh: 19 Nov 2026 (Format Ringkas)'),
    ];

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
            Text('Pilih Format Tanggal', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 12),
            ...options.map((opt) {
              final isSelected = opt.$1 == current;
              return ListTile(
                title: Text(opt.$1, style: RinariTypography.bodyLargeOf(context).copyWith(fontWeight: FontWeight.w600)),
                subtitle: Text(opt.$2, style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12)),
                trailing: isSelected
                    ? const Icon(Icons.check, color: RinariColors.emerald)
                    : null,
                onTap: () {
                  widget.state.setDateFormat(opt.$1);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showCurrencyPicker() {
    final current = widget.state.currency;
    final options = ['IDR (Rp)', 'MYR (RM)', 'SGD (S\$)', 'JPY (¥)', 'SAR (SAR)', 'USD (\$)', 'EUR (€)'];

    _showSimplePicker('Mata Uang Utama', options, current, (val) {
      widget.state.setCurrency(val);
    });
  }

  void _showLanguagePicker() {
    final current = widget.state.language;
    final options = ['Bahasa Indonesia', 'English'];

    _showSimplePicker('Bahasa Aplikasi', options, current, (val) {
      widget.state.setLanguage(val);
    });
  }

  void _showEditProfileDialog() {
    final nameCtrl = TextEditingController(text: widget.state.userName);
    String selectedAvatar = widget.state.userAvatar;
    String? selectedPhotoPath = widget.state.userPhotoPath;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: RinariColors.surfaceOf(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Ubah Profil Pengguna', style: RinariTypography.titleMedium),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 1. Current Avatar / Photo Preview
                Center(
                  child: RinariAvatar(
                    radius: 38,
                    avatarId: selectedAvatar,
                    photoPath: selectedPhotoPath,
                  ),
                ),
                const SizedBox(height: 12),
                // 2. Action buttons for Personal Photo
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final picker = ImagePicker();
                          final picked = await picker.pickImage(
                            source: ImageSource.gallery,
                            maxWidth: 512,
                            maxHeight: 512,
                            imageQuality: 85,
                          );
                          if (picked != null) {
                            final appDir = await getApplicationDocumentsDirectory();
                            final fileName = 'rinari_profile_${DateTime.now().millisecondsSinceEpoch}.jpg';
                            final savedFile = await File(picked.path).copy('${appDir.path}/$fileName');
                            setDialogState(() {
                              selectedPhotoPath = savedFile.path;
                            });
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Gagal memilih foto: format tidak didukung atau dibatalkan.'),
                                backgroundColor: RinariColors.expense,
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: Text(selectedPhotoPath != null ? 'Ganti Foto' : 'Pilih Foto Galeri'),
                    ),
                    if (selectedPhotoPath != null) ...[
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: () {
                          setDialogState(() {
                            selectedPhotoPath = null;
                          });
                        },
                        icon: const Icon(Icons.delete_outline, color: RinariColors.expense, size: 20),
                        tooltip: 'Hapus Foto Pribadi',
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Pengguna',
                    hintText: 'Masukkan nama Anda',
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Pilihan Avatar Ilustratif RINARI', style: RinariTypography.labelSmallOf(context)),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: RinariAvatarPreset.all.map((preset) {
                    final isSel = selectedPhotoPath == null && preset.id == selectedAvatar;
                    return InkWell(
                      onTap: () => setDialogState(() {
                        selectedAvatar = preset.id;
                        selectedPhotoPath = null;
                      }),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSel
                              ? (Theme.of(context).brightness == Brightness.dark
                                  ? RinariColors.emerald.withValues(alpha: 0.25)
                                  : RinariColors.brandPrimaryLight)
                              : RinariColors.surfaceVariantOf(context),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSel ? RinariColors.emerald : RinariColors.borderOf(context),
                            width: isSel ? 1.5 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(preset.icon, size: 18, color: isSel ? RinariColors.emerald : RinariColors.textSecondaryOf(context)),
                            const SizedBox(width: 6),
                            Text(
                              preset.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: isSel ? FontWeight.w700 : FontWeight.w500,
                                color: isSel
                                    ? RinariColors.emerald
                                    : RinariColors.textPrimaryOf(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
            ),
            ElevatedButton(
              onPressed: () {
                widget.state.updateProfile(
                  name: nameCtrl.text,
                  avatar: selectedAvatar,
                  photoPath: selectedPhotoPath,
                );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Profil berhasil diperbarui'),
                    backgroundColor: RinariColors.brandPrimary,
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _showExportDialog() {
    final count = widget.state.transactions.length;
    final isEmpty = count == 0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.file_download_outlined, color: RinariColors.emerald, size: 22),
            const SizedBox(width: 8),
            const Text('Ekspor Data Transaksi', style: RinariTypography.titleMedium),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEmpty
                  ? 'Belum ada catatan transaksi untuk diekspor ke file CSV.'
                  : '$count catatan transaksi siap diekspor dalam format file CSV standar (RFC 4180).',
              style: RinariTypography.bodyMediumOf(context),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: RinariColors.surfaceVariantOf(context),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Kolom: ID, Tanggal, Waktu, Tipe, Deskripsi, Kategori, Nominal, Dompet, Jurnal, Catatan',
                style: RinariTypography.labelSmallOf(context).copyWith(fontSize: 11),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Tutup', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          if (!isEmpty) ...[
            OutlinedButton.icon(
              onPressed: () {
                final csvData = widget.state.exportTransactionsAsCsv();
                Clipboard.setData(ClipboardData(text: csvData));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Berhasil: $count baris CSV telah disalin ke Clipboard!'),
                    backgroundColor: Theme.of(context).brightness == Brightness.dark
                        ? RinariColors.emerald
                        : RinariColors.brandPrimary,
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Salin'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  final dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
                  final fileName = 'rinari_transactions_$dateStr.csv';
                  final csvData = widget.state.exportTransactionsAsCsv();

                  final tempDir = await getTemporaryDirectory();
                  final file = File('${tempDir.path}/$fileName');
                  await file.writeAsString(csvData, flush: true);

                  await Share.shareXFiles(
                    [XFile(file.path, mimeType: 'text/csv', name: fileName)],
                    subject: 'Ekspor Data Transaksi RINARI',
                    text: 'Berikut berkas CSV ekspor catatan transaksi RINARI Anda ($fileName).',
                  );

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('File $fileName siap disimpan atau dibagikan.'),
                        backgroundColor: RinariColors.emerald,
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Gagal mengekspor file CSV: ${e.toString()}'),
                        backgroundColor: RinariColors.expense,
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.share_outlined, size: 16),
              label: const Text('Simpan / Bagikan CSV'),
            ),
          ],
        ],
      ),
    );
  }

  void _showLocalStorageInfo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.security, color: RinariColors.emerald, size: 24),
                const SizedBox(width: 10),
                Text('Penyimpanan Offline & Privasi', style: RinariTypography.titleLargeOf(context)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'RINARI dibangun dengan arsitektur Offline-First murni:\n\n'
              '• Seluruh data dompet, transaksi, dan refleksi jurnal hanya disimpan di memori internal perangkat Anda.\n'
              '• Tidak ada transmisi data ke server analitik atau pihak ketiga.\n'
              '• Anda memegang kendali penuh untuk mengekspor atau menghapus seluruh catatan kapan saja.',
              style: RinariTypography.bodyMediumOf(context),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Saya Mengerti'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteAllData() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Seluruh Data?', style: RinariTypography.titleMedium),
        content: Text(
          'Peringatan: Seluruh data catatan, riwayat transaksi, dompet, dan profil akan dibersihkan permanen dan dikembalikan ke kondisi awal aplikasi.\n\nTindakan ini tidak dapat dibatalkan.',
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
              widget.state.resetAllData();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Seluruh data lokal telah dibersihkan dan dipulihkan ke awal.'),
                  backgroundColor: RinariColors.expense,
                  duration: Duration(seconds: 3),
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

  void _showHelpCenter() {
    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        expand: false,
        builder: (_, scrollController) => ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          children: [
            Text('Pusat Bantuan RINARI', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 14),
            _buildFaqItem('Bagaimana cara kerja Quick Capture?',
                'Cukup ketik pengeluaran atau pemasukan dengan bahasa santai, seperti "Beli kopi 18k" atau "Makan siang 25rb sama parkir 2rb". Sistem akan otomatis mengekstrak nominal, kategori, dan deskripsi.'),
            _buildFaqItem('Apa bedanya transaksi dengan catatan jurnal?',
                'Catatan jurnal adalah renungan emosional tentang uang ("Hari ini harus lebih hemat") tanpa nominal, sedangkan transaksi mencatat nominal riil yang memengaruhi saldo dompet.'),
            _buildFaqItem('Apakah data saya aman?',
                'Sangat aman. Data tersimpan 100% di penyimpanan internal perangkat Anda tanpa pelacakan atau server backend.'),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem(String q, String a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(q, style: RinariTypography.bodyLargeOf(context).copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(a, style: RinariTypography.bodyMediumOf(context)),
        ],
      ),
    );
  }

  void _showFeedbackDialog() {
    final feedbackCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Kirim Masukan', style: RinariTypography.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Kami senang mendengar masukan Anda untuk menyempurnakan RINARI.',
              style: RinariTypography.bodyMediumOf(context),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feedbackCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Tulis ide, kritik, atau saran Anda...',
              ),
            ),
          ],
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
                  content: Text('Terima kasih! Masukan Anda sangat berharga bagi kami.'),
                  backgroundColor: RinariColors.brandPrimary,
                ),
              );
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyPolicy() {
    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kebijakan Privasi RINARI', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 12),
            Text(
              'Prinsip Privasi Kami Sederhana:\n\n'
              '1. Data Keuangan adalah Hak Pribadi: Tidak ada data transaksi yang dijual, disewakan, atau dianalisis untuk profil iklan.\n'
              '2. Nol Pelacakan Pihak Ketiga: RINARI tidak memasang SDK analitik invasif.\n'
              '3. Hak Ekspor & Hapus Penuh: Anda memiliki kontrol mutlak untuk mengekspor data ke CSV atau menghapusnya kapan pun.',
              style: RinariTypography.bodyMediumOf(context),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutApp() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: RinariColors.emerald, size: 24),
            const SizedBox(width: 8),
            const Text('Tentang RINARI', style: RinariTypography.titleMedium),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('RINARI — Your Everyday Money Journal',
                style: RinariTypography.bodyLargeOf(context).copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Versi 1.0.0+1 (Offline-First Edition)',
                style: RinariTypography.labelSmallOf(context).copyWith(color: RinariColors.emerald)),
            const SizedBox(height: 12),
            Text(
              'Aplikasi jurnal keuangan harian berbasis refleksi dan bahasa alami. Dirancang untuk membangun kesadaran finansial yang tenang dan bermakna.',
              style: RinariTypography.bodyMediumOf(context),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _showSimplePicker(String title, List<String> options, String current, ValueChanged<String> onSelect) {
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
                trailing: opt == current ? const Icon(Icons.check, color: RinariColors.emerald) : null,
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

  String _getThemeLabel(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'Terang (Light Mode)';
      case ThemeMode.dark:
        return 'Gelap (OLED Dark Mode)';
      case ThemeMode.system:
        return 'Mengikuti Sistem';
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final reminderSubtitle = widget.state.isReminderEnabled
            ? 'Aktif • Setiap hari pukul ${widget.state.reminderTime.hour.toString().padLeft(2, '0')}:${widget.state.reminderTime.minute.toString().padLeft(2, '0')}'
            : 'Nonaktif';

        return Scaffold(
          appBar: AppBar(
            title: const Text('Pengaturan'),
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              // 1. PERSONALISASI
              _buildSectionHeader('PERSONALISASI'),
              _buildSettingTile(
                title: 'Mode Tampilan',
                subtitle: _getThemeLabel(widget.state.themeMode),
                icon: Icons.palette_outlined,
                onTap: _showThemePicker,
              ),
              _buildSettingTile(
                title: 'Format Tanggal',
                subtitle: widget.state.dateFormat,
                icon: Icons.calendar_today_outlined,
                onTap: _showDateFormatPicker,
              ),
              _buildSettingTile(
                title: 'Mata Uang Utama',
                subtitle: widget.state.currency,
                icon: Icons.currency_exchange,
                onTap: _showCurrencyPicker,
              ),
              _buildSettingTile(
                title: 'Bahasa Aplikasi',
                subtitle: widget.state.language,
                icon: Icons.language,
                onTap: _showLanguagePicker,
              ),
              const SizedBox(height: 20),

              // 2. PENGINGAT & RUTINITAS
              _buildSectionHeader('PENGINGAT & RUTINITAS'),
              _buildSettingTile(
                title: 'Pengingat Jurnal Harian',
                subtitle: reminderSubtitle,
                icon: Icons.notifications_none,
                onTap: _openReminderSheet,
              ),
              const SizedBox(height: 20),

              // 3. AKUN & KEAMANAN
              _buildSectionHeader('AKUN & KEAMANAN'),
              _buildSettingTile(
                title: 'Informasi Profil',
                subtitle: widget.state.hasCustomPhoto
                    ? '${widget.state.userName} (Foto Pribadi)'
                    : '${widget.state.userName} (${RinariAvatarPreset.getById(widget.state.userAvatar).label})',
                icon: Icons.person_outline,
                onTap: _showEditProfileDialog,
              ),
              _buildSettingTile(
                title: 'Status Personal Mode',
                subtitle: 'Aktif • 100% Offline di Perangkat',
                icon: Icons.shield_outlined,
                onTap: _showLocalStorageInfo,
              ),
              _buildSettingTile(
                title: 'Akun Cloud & Kata Sandi',
                subtitle: 'Segera Hadir di Rilis Mendatang (Opsional)',
                icon: Icons.cloud_queue_outlined,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Fitur akun cloud opsional akan hadir di versi mendatang tanpa mengubah model offline saat ini.'),
                      duration: Duration(seconds: 3),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // 4. DATA & PRIVASI
              _buildSectionHeader('DATA & PRIVASI'),
              _buildSettingTile(
                title: 'Ekspor Data Jurnal (CSV)',
                subtitle: 'Salin seluruh riwayat pembukuan format CSV',
                icon: Icons.file_download_outlined,
                onTap: _showExportDialog,
              ),
              _buildSettingTile(
                title: 'Informasi Penyimpanan Lokal',
                subtitle: 'Tersimpan lokal di memori internal perangkat',
                icon: Icons.storage_outlined,
                onTap: _showLocalStorageInfo,
              ),
              _buildSettingTile(
                title: 'Hapus Seluruh Data',
                subtitle: 'Bersihkan seluruh riwayat transaksi & reset akun',
                icon: Icons.delete_forever_outlined,
                textColor: RinariColors.expense,
                onTap: _confirmDeleteAllData,
              ),
              const SizedBox(height: 20),

              // 5. BANTUAN & INFORMASI
              _buildSectionHeader('BANTUAN & INFORMASI'),
              _buildSettingTile(
                title: 'Pusat Bantuan & FAQ',
                subtitle: 'Panduan penggunaan fitur dan journaling',
                icon: Icons.help_outline,
                onTap: _showHelpCenter,
              ),
              _buildSettingTile(
                title: 'Kirim Masukan',
                subtitle: 'Beri saran dan ide untuk pengembangan RINARI',
                icon: Icons.feedback_outlined,
                onTap: _showFeedbackDialog,
              ),
              _buildSettingTile(
                title: 'Kebijakan Privasi',
                subtitle: 'Komitmen perlindungan data dan privasi mutlak',
                icon: Icons.lock_outline,
                onTap: _showPrivacyPolicy,
              ),
              _buildSettingTile(
                title: 'Tentang RINARI',
                subtitle: 'Versi 1.0.0+1 (Offline-First Edition)',
                icon: Icons.info_outline,
                onTap: _showAboutApp,
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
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
}
