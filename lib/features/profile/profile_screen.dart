import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/models/rinari_tier.dart';
import '../../core/state/rinari_state.dart';
import '../../core/theme/rinari_colors.dart';
import '../../core/theme/rinari_typography.dart';
import '../../core/widgets/rinari_avatar.dart';
import '../../l10n/app_localizations.dart';
import '../journals/journal_management_screen.dart';
import '../wallets/wallets_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatelessWidget {
  final RinariState state;
  final VoidCallback? onNavigateToJournal;

  const ProfileScreen({super.key, required this.state, this.onNavigateToJournal});

  void _showEditProfileDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController(text: state.userName);
    String selectedAvatar = state.userAvatar;
    String? selectedPhotoPath = state.userPhotoPath;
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
                          if (context.mounted) {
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
                        await state.updateProfile(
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

  void _showTierRoadmapModal(BuildContext context) {
    final l10n = AppLocalizations.of(context);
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
                    color: RinariColors.emerald.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.auto_awesome, color: RinariColors.emerald, size: 20),
                ),
                const SizedBox(width: 10),
                Text(l10n?.proRoadmapTitle ?? 'Rencana Masa Depan: RINARI Pro',
                    style: RinariTypography.titleLargeOf(context).copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n?.proRoadmapDesc ?? 'RINARI berkomitmen menjaga seluruh fitur dasar gratis dan offline selamanya. Di masa mendatang, paket Pro opsional akan menghadirkan kapabilitas AI lanjutan:',
              style: RinariTypography.bodyMediumOf(context),
            ),
            const SizedBox(height: 16),
            ...TierFeature.upcomingProFeatures.map((feat) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.stars_outlined, color: RinariColors.emerald, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(feat.title,
                              style: RinariTypography.bodyMediumOf(context).copyWith(fontWeight: FontWeight.w700)),
                          Text(feat.description,
                              style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 16),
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        final primaryColor = isDark ? RinariColors.emerald : RinariColors.brandPrimary;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. User Profile Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RinariColors.borderOf(context)),
                ),
                child: Row(
                  children: [
                    RinariAvatar(
                      radius: 26,
                      avatarId: state.userAvatar,
                      photoPath: state.userPhotoPath,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.userName,
                            style: RinariTypography.titleMediumOf(context).copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.shield_outlined, size: 13, color: RinariColors.emerald),
                              const SizedBox(width: 4),
                              Text(
                                l10n?.personalModeOffline ?? 'Personal Mode • Offline-First',
                                style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      onPressed: () => _showEditProfileDialog(context),
                      tooltip: l10n?.editProfileTooltip ?? 'Ubah Profil',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 2. Real Financial Activity Summary Grid
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryCard(
                      context,
                      title: l10n?.totalTransactions ?? 'Total Transaksi',
                      value: '${state.transactions.length}',
                      icon: Icons.receipt_long_outlined,
                      iconColor: primaryColor,
                      onTap: onNavigateToJournal,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSummaryCard(
                      context,
                      title: l10n?.activeWallets ?? 'Dompet Aktif',
                      value: '${state.activeWallets.length}',
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: RinariColors.emerald,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WalletsScreen(state: state),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildSummaryCard(
                      context,
                      title: l10n?.journalContexts ?? 'Konteks Jurnal',
                      value: '${state.journals.length}',
                      icon: Icons.book_outlined,
                      iconColor: isDark ? RinariColors.darkPrimaryInk : RinariColors.brandPrimary,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => JournalManagementScreen(state: state),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 3. Paket Akun & Model Bisnis Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: RinariColors.surfaceOf(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: RinariColors.borderOf(context)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              const Icon(Icons.verified, color: RinariColors.emerald, size: 20),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  l10n?.accountPackageTitle ?? 'Paket Akun RINARI',
                                  overflow: TextOverflow.ellipsis,
                                  style: RinariTypography.titleMediumOf(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: RinariColors.emerald.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: RinariColors.emerald.withOpacity(0.4)),
                          ),
                          child: Text(
                            l10n?.freeTierActive ?? 'FREE TIER AKTIF',
                            style: RinariTypography.labelSmallOf(context).copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: RinariColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n?.freeTierDesc ?? 'Semua fitur esensial pencatatan, multi-dompet, refleksi jurnal, dan ekspor CSV dapat Anda nikmati tanpa batas dan tanpa biaya.',
                      style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => _showTierRoadmapModal(context),
                      icon: const Icon(Icons.rocket_launch_outlined, size: 16),
                      label: Text(l10n?.viewProRoadmap ?? 'Lihat Rencana Fitur Pro (Masa Depan)'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // 4. Pengaturan Cepat & Navigasi
              Text(
                l10n?.managementSection ?? 'MANAJEMEN',
                style: RinariTypography.labelSmall.copyWith(letterSpacing: 0.8),
              ),
              const SizedBox(height: 8),
              _buildMenuTile(
                context,
                title: l10n?.walletManagement ?? 'Manajemen Dompet',
                subtitle: l10n?.walletsSavedSubtitle(state.activeWallets.length) ?? '${state.activeWallets.length} dompet tersimpan',
                icon: Icons.account_balance_wallet_outlined,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => WalletsScreen(state: state),
                    ),
                  );
                },
              ),
              _buildMenuTile(
                context,
                title: l10n?.journalContexts ?? 'Konteks Jurnal',
                subtitle: l10n?.journalContextSubtitle(state.journals.length) ?? '${state.journals.length} konteks pembukuan aktif',
                icon: Icons.auto_stories_outlined,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => JournalManagementScreen(state: state),
                    ),
                  );
                },
              ),
              _buildMenuTile(
                context,
                title: l10n?.fullSettings ?? 'Pengaturan Lengkap',
                subtitle: l10n?.fullSettingsSubtitle ?? 'Personalisasi tema, tanggal, pengingat, dan data',
                icon: Icons.settings_outlined,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SettingsScreen(state: state),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),

              // 5. Informasi Versi
              Center(
                child: Column(
                  children: [
                    Text(
                      l10n?.appMotto ?? 'RINARI — Your Everyday Money Journal',
                      style: RinariTypography.labelSmallOf(context).copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n?.appVersionInfo ?? 'Versi 1.0.0+1 (Offline-First Edition)',
                      style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSummaryCard(
    BuildContext context, {
    required String title,
    required String value,
    required IconData icon,
    required Color iconColor,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          decoration: BoxDecoration(
            color: RinariColors.surfaceOf(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: RinariColors.borderOf(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: iconColor),
              const SizedBox(height: 8),
              Text(
                value,
                style: RinariTypography.titleMediumOf(context).copyWith(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 10),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTile(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback onTap,
  }) {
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
          leading: Icon(icon, color: iconColor, size: 20),
          title: Text(
            title,
            style: RinariTypography.titleMediumOf(context).copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: RinariTypography.bodyMediumOf(context).copyWith(fontSize: 12),
          ),
          trailing: const Icon(Icons.chevron_right, size: 18, color: RinariColors.textTertiary),
          onTap: onTap,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
