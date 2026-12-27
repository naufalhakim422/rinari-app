import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/services/backup_restore_service.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/utils/security_sanitizer.dart';
import '../../core/widgets/rinari_avatar.dart';
import '../../l10n/app_localizations.dart';
import 'reminder_setting_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final RinariState state;
  final Future<File?> Function()? backupFilePicker;
  final Future<void> Function(File backupFile)? onShareBackupFile;
  final Future<Directory> Function()? backupTempDirProvider;
  final Future<void> Function(File csvFile)? onShareCsvFile;
  final Future<Directory> Function()? csvTempDirProvider;
  final DateTime Function()? tempFileNowProvider;

  const SettingsScreen({
    super.key,
    required this.state,
    @visibleForTesting this.backupFilePicker,
    @visibleForTesting this.onShareBackupFile,
    @visibleForTesting this.backupTempDirProvider,
    @visibleForTesting this.onShareCsvFile,
    @visibleForTesting this.csvTempDirProvider,
    @visibleForTesting this.tempFileNowProvider,
  });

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
    final l10n = AppLocalizations.of(context);
    final current = widget.state.themeMode;
    final options = [
      (ThemeMode.system, l10n?.themeSystem ?? 'Mengikuti Sistem', l10n?.themeSystemDesc ?? 'Tema otomatis menyesuaikan pengaturan perangkat'),
      (ThemeMode.light, l10n?.themeLight ?? 'Terang (Light Mode)', l10n?.themeLightDesc ?? 'Latar bersih #FAF9F6 dengan tinta gelap'),
      (ThemeMode.dark, l10n?.themeDark ?? 'Gelap (OLED Dark Mode)', l10n?.themeDarkDesc ?? 'Latar hitam pekat #0D0D0F ramah baterai OLED'),
    ];

    bool isSaving = false;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n?.displayMode ?? 'Mode Tampilan', style: RinariTypography.titleLargeOf(context)),
              const SizedBox(height: 12),
              ...options.map((opt) {
                final isSelected = opt.$1 == current;
                return ListTile(
                  enabled: !isSaving,
                  title: Text(opt.$2, style: RinariTypography.bodyLargeOf(context)),
                  subtitle: Text(opt.$3, style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12)),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: RinariColors.emerald)
                      : null,
                  onTap: isSaving
                      ? null
                      : () async {
                          setModalState(() => isSaving = true);
                          try {
                            await widget.state.setThemeMode(opt.$1);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() => isSaving = false);
                            }
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Gagal menyimpan mode tampilan: $e'),
                                backgroundColor: RinariColors.expense,
                              ),
                            );
                          }
                        },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showDateFormatPicker() {
    final l10n = AppLocalizations.of(context);
    final current = widget.state.dateFormat;
    final isEn = l10n?.localeName == 'en';
    final options = [
      ('dd/MM/yyyy', isEn ? 'Example: 19/11/2026 (Day/Month/Year)' : 'Contoh: 19/11/2026 (Standar Indonesia)'),
      ('MM/dd/yyyy', isEn ? 'Example: 11/19/2026 (US Standard)' : 'Contoh: 11/19/2026 (Standar US)'),
      ('dd MMM yyyy', isEn ? 'Example: 19 Nov 2026 (Short Date)' : 'Contoh: 19 Nov 2026 (Format Ringkas)'),
    ];

    bool isSaving = false;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n?.selectDateFormat ?? 'Pilih Format Tanggal', style: RinariTypography.titleLargeOf(context)),
              const SizedBox(height: 12),
              ...options.map((opt) {
                final isSelected = opt.$1 == current;
                return ListTile(
                  enabled: !isSaving,
                  title: Text(opt.$1, style: RinariTypography.bodyLargeOf(context).copyWith(fontWeight: FontWeight.w600)),
                  subtitle: Text(opt.$2, style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12)),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: RinariColors.emerald)
                      : null,
                  onTap: isSaving
                      ? null
                      : () async {
                          setModalState(() => isSaving = true);
                          try {
                            await widget.state.setDateFormat(opt.$1);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() => isSaving = false);
                            }
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Gagal menyimpan format tanggal: $e'),
                                backgroundColor: RinariColors.expense,
                              ),
                            );
                          }
                        },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  void _showCurrencyPicker() {
    final l10n = AppLocalizations.of(context);
    final current = widget.state.currency;
    final pickerTitle = l10n?.localeName == 'en'
        ? l10n!.defaultWalletCurrency
        : 'Mata Uang Default Dompet Baru';
    final options = [
      ('IDR (Rp)', 'Indonesia', 'Rupiah Indonesia'),
      ('MYR (RM)', 'Malaysia', 'Ringgit Malaysia'),
      ('SGD (S\$)', 'Singapore', 'Singapore Dollar'),
      ('JPY (¥)', 'Japan', 'Japanese Yen'),
      ('CNY (CN¥)', 'China', 'Chinese Yuan (Renminbi)'),
      ('SAR (SAR)', 'Saudi Arabia', 'Saudi Riyal'),
      ('USD (\$)', 'Global / USA', 'US Dollar'),
      ('EUR (€)', 'Eurozone', 'Euro'),
    ];

    bool isSaving = false;
    String? savingOption;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.currency_exchange, color: RinariColors.emerald, size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      pickerTitle,
                      style: RinariTypography.titleLargeOf(context).copyWith(fontSize: 18),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceVariantOf(context),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: RinariColors.borderOf(context)),
                ),
                child: Text(
                  l10n?.defaultWalletCurrencyDesc ??
                      'Menentukan mata uang awal secara otomatis saat Anda membuat dompet baru. Mengubah preferensi ini TIDAK akan mengubah mata uang, nominal, atau saldo dompet dan riwayat transaksi yang sudah ada.',
                  style: RinariTypography.captionOf(context).copyWith(
                    height: 1.4,
                    color: RinariColors.textSecondaryOf(context),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              ...options.map((opt) {
                final isSelected = opt.$1 == current || opt.$1.startsWith(widget.state.currencyCode);
                final isThisSaving = isSaving && savingOption == opt.$1;
                return ListTile(
                  enabled: !isSaving,
                  title: Row(
                    children: [
                      Text(opt.$1, style: RinariTypography.bodyLargeOf(context).copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: RinariColors.surfaceVariantOf(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          opt.$2,
                          style: RinariTypography.captionOf(context).copyWith(fontSize: 10),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(opt.$3, style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12)),
                  trailing: isThisSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : (isSelected ? const Icon(Icons.check, color: RinariColors.emerald) : null),
                  onTap: isSaving
                      ? null
                      : () async {
                          setModalState(() {
                            isSaving = true;
                            savingOption = opt.$1;
                          });
                          try {
                            await widget.state.setCurrency(opt.$1);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Mata uang default dompet baru diubah ke ${opt.$1}. Pengaturan ini hanya memengaruhi dompet yang dibuat berikutnya.',
                                ),
                                backgroundColor: RinariColors.emerald,
                              ),
                            );
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() {
                                isSaving = false;
                                savingOption = null;
                              });
                            }
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Gagal menyimpan mata uang default: $e'),
                                backgroundColor: RinariColors.expense,
                              ),
                            );
                          }
                        },
                );
              }),
            ],
          ),
        ),
        ),
      ),
    );
  }

  void _showLanguagePicker() {
    final l10n = AppLocalizations.of(context);
    final current = widget.state.language;
    final options = ['Bahasa Indonesia', 'English'];

    _showSimplePicker(l10n?.appLanguage ?? 'Bahasa Aplikasi', options, current, (val) async {
      await widget.state.setLanguage(val);
    });
  }

  void _showEditProfileDialog() {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: widget.state.userName);
    String selectedAvatar = widget.state.userAvatar;
    String? selectedPhotoPath = widget.state.userPhotoPath;
    bool isSaving = false;
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => PopScope(
          canPop: !isSaving,
          child: AlertDialog(
          backgroundColor: RinariColors.surfaceOf(context),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(l10n?.editUserProfile ?? 'Ubah Profil Pengguna', style: RinariTypography.titleMedium),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Center(
                  child: RinariAvatar(
                    radius: 38,
                    avatarId: selectedAvatar,
                    photoPath: selectedPhotoPath,
                  ),
                ),
                const SizedBox(height: 12),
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
                              SnackBar(
                                content: Text(l10n?.failedPickPhoto ?? 'Gagal memilih foto: format tidak didukung atau dibatalkan.'),
                                backgroundColor: RinariColors.expense,
                              ),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: Text(selectedPhotoPath != null ? (l10n?.changePhoto ?? 'Ganti Foto') : (l10n?.chooseGalleryPhoto ?? 'Pilih Foto Galeri')),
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
                        tooltip: l10n?.deletePersonalPhoto ?? 'Hapus Foto Pribadi',
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: l10n?.userNameLabel ?? 'Nama Pengguna',
                    hintText: l10n?.userNameHint ?? 'Masukkan nama Anda',
                  ),
                ),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(l10n?.rinariAvatarOptions ?? 'Pilihan Avatar Ilustratif RINARI', style: RinariTypography.labelSmallOf(context)),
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
                              preset.getLocalizedLabel(context),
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
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: Text(l10n?.cancel ?? 'Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setDialogState(() => isSaving = true);
                      try {
                        await widget.state.updateProfile(
                          name: nameCtrl.text,
                          avatar: selectedAvatar,
                          photoPath: selectedPhotoPath,
                        );
                        if (!ctx.mounted) return;
                        Navigator.pop(ctx);
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text(l10n?.profileUpdatedSuccess ?? 'Profil berhasil diperbarui'),
                            backgroundColor: RinariColors.brandPrimary,
                          ),
                        );
                      } catch (e) {
                        if (ctx.mounted) {
                          setDialogState(() => isSaving = false);
                        }
                        messenger.showSnackBar(
                          SnackBar(
                            content: Text('Gagal memperbarui profil: $e'),
                            backgroundColor: RinariColors.expense,
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : Text(l10n?.save ?? 'Simpan'),
            ),
          ],
        ),
      ),
      ),
    );
  }

  void _showExportDialog() {
    final l10n = AppLocalizations.of(context);
    final activeTransactions = widget.state.activeJournalTransactions;
    final count = activeTransactions.length;
    final isEmpty = count == 0;
    final journalName = widget.state.activeJournal?.name ?? (l10n?.localeName == 'en' ? 'Active' : 'Aktif');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.file_download_outlined, color: RinariColors.emerald, size: 22),
            const SizedBox(width: 8),
            Text(l10n?.exportTransactionsDialogTitle ?? 'Ekspor Data Transaksi', style: RinariTypography.titleMedium),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEmpty
                  ? (l10n?.exportEmptyMessage(journalName) ?? 'Belum ada catatan transaksi di jurnal "$journalName" untuk diekspor ke file CSV.')
                  : (l10n?.exportReadyMessage(count, journalName) ?? '$count catatan transaksi dari jurnal "$journalName" siap diekspor dalam format file CSV standar (RFC 4180).'),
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
                l10n?.exportColumnsPreview ?? 'Kolom: ID, Tanggal, Waktu, Tipe, Deskripsi, Kategori, Nominal, Dompet, Jurnal, Catatan, MataUang',
                style: RinariTypography.labelSmallOf(context).copyWith(fontSize: 11),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.close ?? 'Tutup', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          if (!isEmpty) ...[
            OutlinedButton.icon(
              onPressed: () {
                final csvData = widget.state.exportTransactionsAsCsv(locale: l10n?.localeName);
                Clipboard.setData(ClipboardData(text: csvData));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(l10n?.csvCopiedSuccess(count, journalName) ?? 'Berhasil: $count baris CSV jurnal "$journalName" telah disalin ke Clipboard!'),
                    backgroundColor: Theme.of(context).brightness == Brightness.dark
                        ? RinariColors.emerald
                        : RinariColors.brandPrimary,
                    duration: const Duration(seconds: 3),
                  ),
                );
              },
              icon: const Icon(Icons.copy, size: 16),
              label: Text(l10n?.copyCsv ?? 'Salin'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.pop(ctx);
                try {
                  final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
                  final safeName = journalName.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_');
                  final fileName = 'rinari_${safeName}_$dateStr.csv';
                  final csvData = widget.state.exportTransactionsAsCsv(locale: l10n?.localeName);

                  final tempDir = widget.csvTempDirProvider != null
                      ? await widget.csvTempDirProvider!()
                      : await getTemporaryDirectory();
                  final file = File('${tempDir.path}/$fileName');
                  await SecuritySanitizer.cleanupStaleShareTempFiles(
                    tempDir,
                    now: widget.tempFileNowProvider?.call(),
                    excludeFilePath: file.path,
                  );
                  await file.writeAsString(csvData, flush: true);

                  if (widget.onShareCsvFile != null) {
                    await widget.onShareCsvFile!(file);
                  } else {
                    await SharePlus.instance.share(
                      ShareParams(
                        files: [XFile(file.path, mimeType: 'text/csv', name: fileName)],
                        subject: 'RINARI CSV Export - $journalName',
                        text: 'RINARI CSV Export ($fileName)',
                      ),
                    );
                  }

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n?.csvFileReady(fileName) ?? 'File $fileName siap disimpan atau dibagikan.'),
                        backgroundColor: RinariColors.emerald,
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    final safeErr = SecuritySanitizer.sanitizeUiError(e);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(l10n?.csvExportFailed(safeErr) ?? 'Gagal mengekspor file CSV: $safeErr'),
                        backgroundColor: RinariColors.expense,
                        duration: const Duration(seconds: 3),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(Icons.share_outlined, size: 16),
              label: Text(l10n?.saveOrShareCsv ?? 'Simpan / Bagikan CSV'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showEncryptedBackupDialog() async {
    if (!widget.state.isPersistenceMode || !widget.state.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cadangan terenkripsi hanya tersedia saat basis data lokal aktif.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final passCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    bool obscure = true;
    bool isWorking = false;
    String? inlineError;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => PopScope(
          canPop: !isWorking,
          child: AlertDialog(
            backgroundColor: RinariColors.surfaceOf(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Row(
              children: [
                Icon(Icons.enhanced_encryption_outlined, color: RinariColors.emerald, size: 22),
                SizedBox(width: 8),
                Expanded(child: Text('Cadangkan Data Terenkripsi', style: RinariTypography.titleMedium)),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buat cadangan penuh basis data SQLite dengan enkripsi AES-256-GCM dan verifikasi checksum SHA-256.\n\n'
                    'Passphrase tidak disimpan di perangkat dan tidak dapat dipulihkan jika lupa.',
                    style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: obscure,
                    enabled: !isWorking,
                    decoration: InputDecoration(
                      labelText: 'Passphrase Cadangan (min. ${BackupRestoreService.kMinPassphraseLength} karakter)',
                      suffixIcon: IconButton(
                        icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                        onPressed: () => setDialogState(() => obscure = !obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: confirmCtrl,
                    obscureText: obscure,
                    enabled: !isWorking,
                    decoration: const InputDecoration(
                      labelText: 'Konfirmasi Passphrase',
                    ),
                  ),
                  if (inlineError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      inlineError!,
                      style: const TextStyle(color: RinariColors.expense, fontSize: 12),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: isWorking ? null : () => Navigator.pop(ctx),
                child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
              ),
              ElevatedButton.icon(
                onPressed: isWorking
                    ? null
                    : () async {
                        final pass = passCtrl.text;
                        final confirm = confirmCtrl.text;
                        final passError = BackupRestoreService.validatePassphraseError(pass);
                        if (passError != null) {
                          setDialogState(() {
                            inlineError = passError;
                          });
                          return;
                        }
                        if (pass != confirm) {
                          setDialogState(() {
                            inlineError = 'Konfirmasi passphrase tidak cocok.';
                          });
                          return;
                        }

                        setDialogState(() {
                          inlineError = null;
                          isWorking = true;
                        });
                        try {
                          final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
                          final fileName = 'rinari_backup_$dateStr.rinari';
                          final tempDir = widget.backupTempDirProvider != null
                              ? await widget.backupTempDirProvider!()
                              : await getTemporaryDirectory();
                          final outFile = File('${tempDir.path}/$fileName');
                          await SecuritySanitizer.cleanupStaleShareTempFiles(
                            tempDir,
                            now: widget.tempFileNowProvider?.call(),
                            excludeFilePath: outFile.path,
                          );

                          final result = await widget.state.createEncryptedBackup(
                            outputFile: outFile,
                            passphrase: pass,
                            workingRootDir: tempDir,
                          );

                          if (widget.onShareBackupFile != null) {
                            await widget.onShareBackupFile!(result.backupFile);
                          } else {
                            await SharePlus.instance.share(
                              ShareParams(
                                files: [
                                  XFile(
                                    result.backupFile.path,
                                    mimeType: 'application/octet-stream',
                                    name: fileName,
                                  ),
                                ],
                                subject: 'RINARI Encrypted Backup ($fileName)',
                                text: 'RINARI Encrypted Backup — SHA-256: ${result.payloadSha256}',
                              ),
                            );
                          }

                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Cadangan terenkripsi siap (${result.transactionCount} transaksi, ${result.walletCount} dompet).',
                              ),
                              backgroundColor: RinariColors.emerald,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() {
                              isWorking = false;
                              inlineError =
                                  'Gagal membuat cadangan: ${SecuritySanitizer.sanitizeUiError(e)}';
                            });
                          }
                        }
                      },
                icon: isWorking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.lock_outline, size: 16),
                label: const Text('Buat Cadangan'),
              ),
            ],
          ),
        ),
      ),
    );
    passCtrl.dispose();
    confirmCtrl.dispose();
  }

  Future<void> _startEncryptedRestoreFlow() async {
    if (!widget.state.isPersistenceMode || !widget.state.isReady) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pemulihan cadangan hanya tersedia saat basis data lokal aktif.'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    File? pickedFile;
    try {
      if (widget.backupFilePicker != null) {
        pickedFile = await widget.backupFilePicker!();
      } else {
        final picked = await FilePicker.pickFile(
          type: FileType.any,
        );
        final path = picked?.path;
        if (path != null && path.trim().isNotEmpty) {
          pickedFile = File(path);
        }
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal memilih file cadangan: ${SecuritySanitizer.sanitizeUiError(e)}'),
          backgroundColor: RinariColors.expense,
        ),
      );
      return;
    }

    if (pickedFile == null || !mounted) return;

    final passCtrl = TextEditingController();
    bool obscure = true;
    bool isInspecting = false;
    String? inlineError;
    BackupInspectionResult? inspection;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => PopScope(
          canPop: !isInspecting,
          child: AlertDialog(
            backgroundColor: RinariColors.surfaceOf(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Masukkan Passphrase Cadangan', style: RinariTypography.titleMedium),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'File akan didekripsi dan diverifikasi terlebih dahulu di staging terisolasi sebelum mengubah data Anda.',
                  style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 13),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: obscure,
                  enabled: !isInspecting,
                  decoration: InputDecoration(
                    labelText: 'Passphrase Cadangan',
                    suffixIcon: IconButton(
                      icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setDialogState(() => obscure = !obscure),
                    ),
                  ),
                ),
                if (inlineError != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    inlineError!,
                    style: const TextStyle(color: RinariColors.expense, fontSize: 12),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: isInspecting ? null : () => Navigator.pop(ctx),
                child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
              ),
              ElevatedButton(
                onPressed: isInspecting
                    ? null
                    : () async {
                        final pass = passCtrl.text;
                        final passError = BackupRestoreService.validatePassphraseError(pass);
                        if (passError != null) {
                          setDialogState(() {
                            inlineError = passError;
                          });
                          return;
                        }
                        setDialogState(() {
                          inlineError = null;
                          isInspecting = true;
                        });
                        try {
                          final tempDir = widget.backupTempDirProvider != null
                              ? await widget.backupTempDirProvider!()
                              : null;
                          inspection = await widget.state.inspectEncryptedBackup(
                            backupFile: pickedFile!,
                            passphrase: pass,
                            workingRootDir: tempDir,
                          );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() {
                              isInspecting = false;
                              inlineError =
                                  'Verifikasi cadangan gagal: ${SecuritySanitizer.sanitizeUiError(e)}';
                            });
                          }
                        }
                      },
                child: isInspecting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('Verifikasi File'),
              ),
            ],
          ),
        ),
      ),
    );
    passCtrl.dispose();

    final verifiedInspection = inspection;
    if (verifiedInspection == null) return;

    try {
      if (!mounted) return;
      bool consentChecked = false;
      bool isRestoring = false;
      String? restoreError;

      final localTimeStr = DateFormat('dd MMM yyyy HH:mm').format(
        verifiedInspection.createdAtUtc.toLocal(),
      );

      await showDialog<void>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDialogState) => PopScope(
            canPop: !isRestoring,
            child: AlertDialog(
              backgroundColor: RinariColors.surfaceOf(context),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: RinariColors.warning, size: 22),
                  SizedBox(width: 8),
                  Expanded(child: Text('Konfirmasi Pulihkan Data', style: RinariTypography.titleMedium)),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cadangan tervalidasi (integrity & SHA-256 cocok):',
                      style: RinariTypography.bodyMediumOf(context).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '• Dibuat: $localTimeStr\n'
                      '• Skema: V${verifiedInspection.schemaVersion}\n'
                      '• Isi: ${verifiedInspection.journalCount} jurnal, ${verifiedInspection.walletCount} dompet, ${verifiedInspection.transactionCount} transaksi',
                      style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    CheckboxListTile(
                      value: consentChecked,
                      enabled: !isRestoring,
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        'Saya menyetujui data lokal saat ini diganti dengan cadangan di atas.',
                        style: TextStyle(fontSize: 13),
                      ),
                      onChanged: (val) => setDialogState(() => consentChecked = val ?? false),
                    ),
                    if (restoreError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        restoreError!,
                        style: const TextStyle(color: RinariColors.expense, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isRestoring ? null : () => Navigator.pop(ctx),
                  child: Text('Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
                ),
                ElevatedButton(
                  onPressed: (!consentChecked || isRestoring)
                      ? null
                      : () async {
                          setDialogState(() {
                            restoreError = null;
                            isRestoring = true;
                          });
                          try {
                            await widget.state.restoreFromVerifiedBackup(
                              inspection: verifiedInspection,
                              userConfirmedOverwrite: consentChecked,
                            );
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Data keuangan berhasil dipulihkan dari cadangan terenkripsi.'),
                                backgroundColor: RinariColors.emerald,
                                duration: Duration(seconds: 3),
                              ),
                            );
                          } catch (e) {
                            if (ctx.mounted) {
                              setDialogState(() {
                                isRestoring = false;
                                restoreError =
                                    'Gagal memulihkan data: ${SecuritySanitizer.sanitizeUiError(e)}';
                              });
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(backgroundColor: RinariColors.brandPrimary),
                  child: isRestoring
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Timpa & Pulihkan'),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      await verifiedInspection.disposeStaging();
    }
  }

  void _showLocalStorageInfo() {
    final l10n = AppLocalizations.of(context);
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
                Text(l10n?.offlineStorageAndPrivacy ?? 'Penyimpanan Offline & Privasi', style: RinariTypography.titleLargeOf(context)),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n?.offlineStorageExplanation ??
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
                child: Text(l10n?.iUnderstand ?? 'Saya Mengerti'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteAllData() {
    final l10n = AppLocalizations.of(context);
    bool isResetting = false;
    final messenger = ScaffoldMessenger.of(context);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => PopScope(
          canPop: !isResetting,
          child: AlertDialog(
            backgroundColor: RinariColors.surfaceOf(context),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text(l10n?.resetAllDataConfirmTitle ?? 'Hapus Seluruh Data?', style: RinariTypography.titleMedium),
            content: Text(
              l10n?.resetAllDataConfirmMessage ??
                  'Peringatan: Seluruh data catatan, riwayat transaksi, dompet, dan profil akan dibersihkan permanen dan dikembalikan ke kondisi awal aplikasi.\n\nTindakan ini tidak dapat dibatalkan.',
              style: RinariTypography.bodyMediumOf(context),
            ),
            actions: [
              TextButton(
                onPressed: isResetting ? null : () => Navigator.pop(ctx),
                child: Text(l10n?.cancel ?? 'Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
              ),
              ElevatedButton(
                onPressed: isResetting
                    ? null
                    : () async {
                        setDialogState(() => isResetting = true);
                        try {
                          await widget.state.resetAllData();
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(l10n?.resetAllDataSuccess ?? 'Seluruh data lokal telah dibersihkan dan dipulihkan ke awal.'),
                              backgroundColor: RinariColors.expense,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        } catch (e) {
                          if (ctx.mounted) {
                            setDialogState(() => isResetting = false);
                          }
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text('Gagal menghapus seluruh data: $e'),
                              backgroundColor: RinariColors.expense,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        }
                      },
                style: ElevatedButton.styleFrom(backgroundColor: RinariColors.expense),
                child: isResetting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(l10n?.deletePermanently ?? 'Hapus Permanen'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showHelpCenter() {
    final l10n = AppLocalizations.of(context);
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
            Text(l10n?.helpCenterTitle ?? 'Pusat Bantuan RINARI', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 14),
            _buildFaqItem(
              l10n?.faqQ1 ?? 'Bagaimana cara kerja Quick Capture?',
              l10n?.faqA1 ?? 'Cukup ketik pengeluaran atau pemasukan dengan bahasa santai, seperti "Beli kopi 18k" atau "Makan siang 25rb sama parkir 2rb". Sistem akan otomatis mengekstrak nominal, kategori, dan deskripsi.',
            ),
            _buildFaqItem(
              l10n?.faqQ2 ?? 'Apa bedanya transaksi dengan catatan jurnal?',
              l10n?.faqA2 ?? 'Catatan jurnal adalah renungan emosional tentang uang ("Hari ini harus lebih hemat") tanpa nominal, sedangkan transaksi mencatat nominal riil yang memengaruhi saldo dompet.',
            ),
            _buildFaqItem(
              l10n?.faqQ3 ?? 'Apakah data saya aman?',
              l10n?.faqA3 ?? 'Sangat aman. Data tersimpan 100% di penyimpanan internal perangkat Anda tanpa pelacakan atau server backend.',
            ),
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
    final l10n = AppLocalizations.of(context);
    final feedbackCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(l10n?.sendFeedbackDialogTitle ?? 'Kirim Masukan', style: RinariTypography.titleMedium),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n?.sendFeedbackPrompt ?? 'Kami senang mendengar masukan Anda untuk menyempurnakan RINARI.',
              style: RinariTypography.bodyMediumOf(context),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feedbackCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: l10n?.sendFeedbackHint ?? 'Tulis ide, kritik, atau saran Anda...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.cancel ?? 'Batal', style: TextStyle(color: RinariColors.textSecondaryOf(context))),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(l10n?.sendFeedbackSuccess ?? 'Terima kasih! Masukan Anda sangat berharga bagi kami.'),
                  backgroundColor: RinariColors.brandPrimary,
                ),
              );
            },
            child: Text(l10n?.sendFeedbackButton ?? 'Kirim'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyPolicy() {
    final l10n = AppLocalizations.of(context);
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
            Text(l10n?.privacyPolicyTitle ?? 'Kebijakan Privasi RINARI', style: RinariTypography.titleLargeOf(context)),
            const SizedBox(height: 12),
            Text(
              l10n?.privacyPolicyContent ??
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
                child: Text(l10n?.close ?? 'Tutup'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutApp() {
    final l10n = AppLocalizations.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RinariColors.surfaceOf(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.info_outline, color: RinariColors.emerald, size: 24),
            const SizedBox(width: 8),
            Text(l10n?.aboutRinari ?? 'Tentang RINARI', style: RinariTypography.titleMedium),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n?.appMotto ?? 'RINARI — Your Everyday Money Journal',
                style: RinariTypography.bodyLargeOf(context).copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(l10n?.aboutRinariSubtitle ?? 'Versi 1.0.0+1 (Offline-First Edition)',
                style: RinariTypography.labelSmallOf(context).copyWith(color: RinariColors.emerald)),
            const SizedBox(height: 12),
            Text(
              l10n?.aboutRinariDescription ??
                  'Aplikasi jurnal keuangan harian berbasis refleksi dan bahasa alami. Dirancang untuk membangun kesadaran finansial yang tenang dan bermakna.',
              style: RinariTypography.bodyMediumOf(context),
            ),
          ],
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n?.close ?? 'Tutup'),
          ),
        ],
      ),
    );
  }

  void _showSimplePicker(
    String title,
    List<String> options,
    String current,
    Future<void> Function(String) onSelect,
  ) {
    bool isSaving = false;
    final messenger = ScaffoldMessenger.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: RinariColors.surfaceOf(context),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: RinariTypography.titleLargeOf(context)),
              const SizedBox(height: 12),
              ...options.map((opt) {
                return ListTile(
                  enabled: !isSaving,
                  title: Text(opt, style: RinariTypography.bodyLargeOf(context)),
                  trailing: opt == current ? const Icon(Icons.check, color: RinariColors.emerald) : null,
                  onTap: isSaving
                      ? null
                      : () async {
                          setModalState(() => isSaving = true);
                          try {
                            await onSelect(opt);
                            if (!ctx.mounted) return;
                            Navigator.pop(ctx);
                          } catch (e) {
                            if (ctx.mounted) {
                              setModalState(() => isSaving = false);
                            }
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text('Gagal menyimpan pilihan: $e'),
                                backgroundColor: RinariColors.expense,
                              ),
                            );
                          }
                        },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  String _getThemeLabel(ThemeMode mode, AppLocalizations? l10n) {
    switch (mode) {
      case ThemeMode.light:
        return l10n?.themeLight ?? 'Terang (Light Mode)';
      case ThemeMode.dark:
        return l10n?.themeDark ?? 'Gelap (OLED Dark Mode)';
      case ThemeMode.system:
        return l10n?.themeSystem ?? 'Mengikuti Sistem';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final activeReminders =
            widget.state.reminders.where((r) => r.isEnabled).toList();
        final String reminderSubtitle;
        if (activeReminders.isEmpty) {
          reminderSubtitle = l10n?.reminderSubtitleInactive ?? 'Nonaktif';
        } else if (activeReminders.length == 1) {
          final t = activeReminders.first.time;
          final timeStr =
              '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
          reminderSubtitle = l10n?.reminderSubtitleActive(timeStr) ??
              'Aktif • Setiap hari pukul $timeStr';
        } else {
          reminderSubtitle = l10n?.reminderSubtitleMultiple(
                  activeReminders.length.toString()) ??
              '${activeReminders.length} pengingat aktif';
        }

        final profileSubtitle = widget.state.hasCustomPhoto
            ? (l10n?.customPhotoSubtitle(widget.state.userName) ?? '${widget.state.userName} (Foto Pribadi)')
            : (l10n?.presetAvatarSubtitle(
                    widget.state.userName,
                    RinariAvatarPreset.getLocalizedLabelById(context, widget.state.userAvatar)) ??
                '${widget.state.userName} (${RinariAvatarPreset.getById(widget.state.userAvatar).label})');

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n?.settingsTitle ?? 'Pengaturan'),
          ),
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            children: [
              // 1. PERSONALISASI
              _buildSectionHeader(l10n?.personalizationSection ?? 'PERSONALISASI'),
              _buildSettingTile(
                title: l10n?.displayMode ?? 'Mode Tampilan',
                subtitle: _getThemeLabel(widget.state.themeMode, l10n),
                icon: Icons.palette_outlined,
                onTap: _showThemePicker,
              ),
              _buildSettingTile(
                title: l10n?.dateFormat ?? 'Format Tanggal',
                subtitle: widget.state.dateFormat,
                icon: Icons.calendar_today_outlined,
                onTap: _showDateFormatPicker,
              ),
              _buildSettingTile(
                title: l10n?.localeName == 'en'
                    ? l10n!.defaultWalletCurrency
                    : 'Mata Uang Default Dompet Baru',
                subtitle: l10n?.defaultWalletCurrencySubtitle(widget.state.currency) ?? '${widget.state.currency} • Hanya untuk dompet baru',
                icon: Icons.currency_exchange,
                onTap: _showCurrencyPicker,
              ),
              _buildSettingTile(
                title: l10n?.appLanguage ?? 'Bahasa Aplikasi',
                subtitle: widget.state.language,
                icon: Icons.language,
                onTap: _showLanguagePicker,
              ),
              const SizedBox(height: 20),

              // 2. PENGINGAT & RUTINITAS
              _buildSectionHeader(l10n?.reminderSection ?? 'PENGINGAT & RUTINITAS'),
              _buildSettingTile(
                title: l10n?.dailyJournalReminder ?? 'Pengingat Jurnal Harian',
                subtitle: reminderSubtitle,
                icon: Icons.notifications_none,
                onTap: _openReminderSheet,
              ),
              const SizedBox(height: 20),

              // 3. AKUN & KEAMANAN
              _buildSectionHeader(l10n?.accountAndSecuritySection ?? 'AKUN & KEAMANAN'),
              _buildSettingTile(
                title: l10n?.profileInfo ?? 'Informasi Profil',
                subtitle: profileSubtitle,
                icon: Icons.person_outline,
                onTap: _showEditProfileDialog,
              ),
              _buildSettingTile(
                title: l10n?.personalModeStatus ?? 'Status Personal Mode',
                subtitle: l10n?.personalModeStatusSubtitle ?? 'Aktif • 100% Offline di Perangkat',
                icon: Icons.shield_outlined,
                onTap: _showLocalStorageInfo,
              ),
              _buildSettingTile(
                title: l10n?.cloudAccountTitle ?? 'Akun Cloud & Kata Sandi',
                subtitle: l10n?.cloudAccountSubtitle ?? 'Segera Hadir di Rilis Mendatang (Opsional)',
                icon: Icons.cloud_queue_outlined,
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(l10n?.cloudAccountNotice ?? 'Fitur akun cloud opsional akan hadir di versi mendatang tanpa mengubah model offline saat ini.'),
                      duration: const Duration(seconds: 3),
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // 4. DATA & PRIVASI
              _buildSectionHeader(l10n?.dataAndPrivacySection ?? 'DATA & PRIVASI'),
              _buildSettingTile(
                title: 'Cadangkan Data Terenkripsi',
                subtitle: 'Simpan cadangan penuh SQLite berpassword (AES-256 + SHA-256)',
                icon: Icons.enhanced_encryption_outlined,
                onTap: _showEncryptedBackupDialog,
              ),
              _buildSettingTile(
                title: 'Pulihkan Data dari Cadangan',
                subtitle: 'Impor cadangan terenkripsi dengan verifikasi integritas',
                icon: Icons.restore_page_outlined,
                onTap: _startEncryptedRestoreFlow,
              ),
              _buildSettingTile(
                title: l10n?.exportJournalCsvTitle ?? 'Ekspor Data Jurnal (CSV)',
                subtitle: l10n?.exportJournalCsvSubtitle ?? 'Salin seluruh riwayat pembukuan format CSV',
                icon: Icons.file_download_outlined,
                onTap: _showExportDialog,
              ),
              _buildSettingTile(
                title: l10n?.localStorageInfoTitle ?? 'Informasi Penyimpanan Lokal',
                subtitle: l10n?.localStorageInfoSubtitle ?? 'Tersimpan lokal di memori internal perangkat',
                icon: Icons.storage_outlined,
                onTap: _showLocalStorageInfo,
              ),
              _buildSettingTile(
                title: l10n?.deleteAllDataTitle ?? 'Hapus Seluruh Data',
                subtitle: l10n?.deleteAllDataSubtitle ?? 'Bersihkan seluruh riwayat transaksi & reset akun',
                icon: Icons.delete_forever_outlined,
                textColor: RinariColors.expense,
                onTap: _confirmDeleteAllData,
              ),
              const SizedBox(height: 20),

              // 5. BANTUAN & INFORMASI
              _buildSectionHeader(l10n?.helpAndInfoSection ?? 'BANTUAN & INFORMASI'),
              _buildSettingTile(
                title: l10n?.helpCenter ?? 'Pusat Bantuan & FAQ',
                subtitle: l10n?.helpCenterSubtitle ?? 'Panduan penggunaan fitur dan journaling',
                icon: Icons.help_outline,
                onTap: _showHelpCenter,
              ),
              _buildSettingTile(
                title: l10n?.sendFeedback ?? 'Kirim Masukan',
                subtitle: l10n?.sendFeedbackSubtitle ?? 'Beri saran dan ide untuk pengembangan RINARI',
                icon: Icons.feedback_outlined,
                onTap: _showFeedbackDialog,
              ),
              _buildSettingTile(
                title: l10n?.privacyPolicy ?? 'Kebijakan Privasi',
                subtitle: l10n?.privacyPolicySubtitle ?? 'Komitmen perlindungan data dan privasi mutlak',
                icon: Icons.lock_outline,
                onTap: _showPrivacyPolicy,
              ),
              _buildSettingTile(
                title: l10n?.aboutRinari ?? 'Tentang RINARI',
                subtitle: l10n?.aboutRinariSubtitle ?? 'Versi 1.0.0+1 (Offline-First Edition)',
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
