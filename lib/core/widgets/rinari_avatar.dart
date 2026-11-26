import 'dart:io';
import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../theme/rinari_colors.dart';

class RinariAvatarPreset {
  final String id;
  final String label;
  final IconData icon;

  const RinariAvatarPreset({
    required this.id,
    required this.label,
    required this.icon,
  });

  static const List<RinariAvatarPreset> all = [
    RinariAvatarPreset(id: 'rinari_monogram', label: 'Monogram R', icon: Icons.adjust),
    RinariAvatarPreset(id: 'rinari_leaf', label: 'Daun Tumbuh', icon: Icons.eco),
    RinariAvatarPreset(id: 'rinari_vault', label: 'Brankas Aman', icon: Icons.shield_outlined),
    RinariAvatarPreset(id: 'rinari_growth', label: 'Pertumbuhan', icon: Icons.trending_up),
    RinariAvatarPreset(id: 'rinari_compass', label: 'Kompas Arah', icon: Icons.explore_outlined),
    RinariAvatarPreset(id: 'rinari_journal', label: 'Buku Jurnal', icon: Icons.menu_book_outlined),
    RinariAvatarPreset(id: 'rinari_zen', label: 'Ketenangan', icon: Icons.spa_outlined),
    RinariAvatarPreset(id: 'rinari_user', label: 'Siluet Profil', icon: Icons.person_outline),
  ];

  static RinariAvatarPreset getById(String id) {
    return all.firstWhere((p) => p.id == id, orElse: () => all.first);
  }

  String getLocalizedLabel(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    switch (id) {
      case 'rinari_monogram':
        return l10n?.avatarPresetMonogram ?? label;
      case 'rinari_leaf':
        return l10n?.avatarPresetLeaf ?? label;
      case 'rinari_vault':
        return l10n?.avatarPresetVault ?? label;
      case 'rinari_growth':
        return l10n?.avatarPresetGrowth ?? label;
      case 'rinari_compass':
        return l10n?.avatarPresetCompass ?? label;
      case 'rinari_journal':
        return l10n?.avatarPresetJournal ?? label;
      case 'rinari_zen':
        return l10n?.avatarPresetZen ?? label;
      case 'rinari_user':
        return l10n?.avatarPresetUser ?? label;
      default:
        return label;
    }
  }

  static String getLocalizedLabelById(BuildContext context, String id) {
    return getById(id).getLocalizedLabel(context);
  }
}

class RinariAvatar extends StatelessWidget {
  final double radius;
  final String avatarId;
  final String? photoPath;
  final VoidCallback? onTap;

  const RinariAvatar({
    super.key,
    this.radius = 26,
    required this.avatarId,
    this.photoPath,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final file = (photoPath != null && photoPath!.isNotEmpty) ? File(photoPath!) : null;
    final hasValidFile = file != null && file.existsSync();

    Widget content;
    if (hasValidFile) {
      content = ClipOval(
        child: Image.file(
          file,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => _buildPreset(isDark, context),
        ),
      );
    } else {
      content = _buildPreset(isDark, context);
    }

    if (onTap != null) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: content,
      );
    }
    return content;
  }

  Widget _buildPreset(bool isDark, BuildContext context) {
    // Kompatibilitas mundur dengan emoji avatar lama (Phase 1.5)
    final isOldEmoji = avatarId.runes.length <= 2 && !avatarId.startsWith('rinari_');
    if (isOldEmoji) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: isDark
            ? RinariColors.emerald.withValues(alpha: 0.2)
            : RinariColors.brandPrimaryLight,
        child: Text(
          avatarId,
          style: TextStyle(fontSize: radius * 0.9),
        ),
      );
    }

    final preset = RinariAvatarPreset.getById(avatarId);
    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: RinariColors.surfaceVariantOf(context),
        border: Border.all(
          color: RinariColors.emerald.withValues(alpha: isDark ? 0.4 : 0.3),
          width: 1.5,
        ),
      ),
      child: Center(
        child: Icon(
          preset.icon,
          size: radius * 1.1,
          color: RinariColors.emerald,
        ),
      ),
    );
  }
}
